// Local macOS link counters only. No sockets, route probes, subprocesses or logs.
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/sysctl.h>
#include <net/if.h>
#include <net/if_dl.h>
#include <net/route.h>
#include <errno.h>
#include <poll.h>
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

enum { MAX_LINKS = 128, MAX_BYTES = 16 * 1024 * 1024, INTERVAL_MS = 5000 };
typedef struct {
    char name[IF_NAMESIZE];
    unsigned index;
    uint64_t rx, tx;
} Link;
typedef struct {
    Link links[MAX_LINKS];
    size_t count;
    uint64_t continuous, awake;
} Sample;

static void add_link(Sample *sample, const unsigned char *message, size_t length) {
    struct if_msghdr2 info;
    if (length < sizeof info || sample->count >= MAX_LINKS) return;
    memcpy(&info, message, sizeof info);
    if ((info.ifm_flags & (IFF_UP | IFF_RUNNING | IFF_LOOPBACK)) !=
        (IFF_UP | IFF_RUNNING)) return;

    // RTM_IFINFO2 normally carries the link name immediately after its header.
    const size_t prefix = offsetof(struct sockaddr_dl, sdl_data);
    struct sockaddr_dl dl = {0};
    char name[IF_NAMESIZE] = {0};
    if ((info.ifm_addrs & (RTA_IFP | (RTA_IFP - 1))) == RTA_IFP &&
        length >= sizeof info + prefix) {
        memcpy(&dl, message + sizeof info, prefix);
        if (dl.sdl_family == AF_LINK && dl.sdl_nlen < sizeof name &&
            prefix + dl.sdl_nlen <= dl.sdl_len && dl.sdl_len <= length - sizeof info)
            memcpy(name, message + sizeof info + prefix, dl.sdl_nlen);
    }
    if (!name[0] && !if_indextoname(info.ifm_index, name)) return;
    if (name[0] != 'e' || name[1] != 'n' || !name[2] ||
        strspn(name + 2, "0123456789") != strlen(name + 2)) return;
    Link *link = &sample->links[sample->count++];
    memcpy(link->name, name, sizeof name);
    link->index = info.ifm_index;
    link->rx = info.ifm_data.ifi_ibytes;
    link->tx = info.ifm_data.ifi_obytes;
}

static void snapshot(Sample *sample, unsigned char **buf, size_t *capacity) {
    int mib[] = {CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0};
    sample->count = 0;
    sample->continuous = clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW);
    sample->awake = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    size_t bytes = *capacity;
    if (!*buf || sysctl(mib, 6, *buf, &bytes, NULL, 0) < 0) {
        if (*buf && errno != ENOMEM) return;
        bytes = 0;
        if (sysctl(mib, 6, NULL, &bytes, NULL, 0) < 0 ||
            !bytes || bytes > MAX_BYTES - 16384) return;
        bytes += 16384; // Allow interfaces to appear between size and data reads.
        unsigned char *larger = realloc(*buf, bytes);
        if (!larger) return;
        *buf = larger;
        *capacity = bytes;
        if (sysctl(mib, 6, *buf, &bytes, NULL, 0) < 0) return;
    }
    if (bytes > *capacity) return;
    for (size_t offset = 0; offset < bytes;) {
        const unsigned char *msg = *buf + offset;
        uint16_t length;
        if (bytes - offset < 4) { sample->count = 0; return; }
        memcpy(&length, msg, sizeof length);
        if (length < 4 || length > bytes - offset) { sample->count = 0; return; }
        if (msg[2] == RTM_VERSION && msg[3] == RTM_IFINFO2)
            add_link(sample, msg, length);
        offset += length;
    }
}

static int report(const Sample *before, const Sample *after) {
    double rx = 0, tx = 0;
    const double elapsed = (after->continuous - before->continuous) / 1e9;
    const double awake = (after->awake - before->awake) / 1e9;
    // Rebase after sleep, a delayed sample, a new interface, or counter reset.
    if (elapsed >= 1 && elapsed <= 8 && elapsed - awake < 0.5) {
        for (size_t i = 0; i < after->count; ++i) {
            const Link *now = &after->links[i];
            for (size_t j = 0; j < before->count; ++j) {
                const Link *prev = &before->links[j];
                if (now->index != prev->index || strcmp(now->name, prev->name)) continue;
                if (now->rx >= prev->rx && now->tx >= prev->tx) {
                    rx += (now->rx - prev->rx) / elapsed;
                    tx += (now->tx - prev->tx) / elapsed;
                }
                break;
            }
        }
    }
    return printf("{\"rx\":%.0f,\"tx\":%.0f}\n", rx, tx) >= 0 && fflush(stdout) == 0;
}

int main(void) {
    const pid_t parent = getppid();
    if (parent <= 1) return 0;
    signal(SIGPIPE, SIG_IGN);
    unsigned char *buf = NULL;
    size_t capacity = 0;
    Sample pair[2] = {0};
    unsigned index = 0;
    snapshot(&pair[index], &buf, &capacity);
    struct pollfd output = {.fd = STDOUT_FILENO, .events = 0};
    while (getppid() == parent) {
        // An empty interest mask still reports a closed reader or invalid pipe.
        int ready = poll(&output, 1, INTERVAL_MS);
        if (ready < 0 && errno == EINTR) continue;
        if (ready != 0 || getppid() != parent) break;
        snapshot(&pair[index ^ 1], &buf, &capacity);
        if (!report(&pair[index], &pair[index ^ 1])) break;
        index ^= 1;
    }
    free(buf);
    return 0;
}
