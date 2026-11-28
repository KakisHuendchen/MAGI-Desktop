# Public release gate — unsigned-by-Developer-ID community build

## Completed on the local test build (static checks only)

- [x] DMG SHA-256 matched the supplied digest.
- [x] ARM64 launcher and bundled Node runtime identified in prior static audit.
- [x] Common personal paths and credential patterns not found in prior static scan of the DMG; this is not exhaustive.
- [x] Sanitized checksum uses a relative filename.
- [x] Documentation and illustrative GIF prepared without actual chats or account details.

## Blocking release tasks

- [ ] Export only the live engine, CSS, launcher source and build files; remove hard-coded developer paths, histories, caches, personal data and logs. Review source, binary strings, Git commit identity and metadata.
- [ ] Determine actual reused third-party code and include original license notices; choose a license for project-owned code only.
- [ ] Remove or authorize original NERV artwork in every location (SVG, embedded SVG, icon, documentation and screenshots); review project/product naming and applicable client terms. Do not distribute proprietary client code.
- [ ] Harden CDP startup: verify genuine expected client identity and listener ownership before either engine connects; reject unexpected targets; verify localhost-only binding; avoid unnecessary debugging exposure. Prefer a safer isolated transport if supported. Validate what other local processes can access and document remaining risks. Never expose CDP on the LAN.
- [ ] Use a supported, patched Node version; verify upstream checksum and include complete license. Pin exact versions rather than taking the developer's ambient Node version.
- [ ] Rebuild the public DMG with only reviewed files. Keep ad-hoc signing as needed; Developer ID/notarization intentionally omitted by maintainer. Explain the first-launch warning; do not ask users to disable system-wide protections.
- [ ] On a second clean Apple Silicon Mac, download the actual DMG through a browser (quarantine enabled), verify its hash, install and launch without Terminal, Node or Homebrew. Check the per-app approval path with Gatekeeper enabled.
- [ ] Verify first-launch detection, unsupported version warning, ten-second animation, UI ready condition, chat/work transitions, resize, code/chart views, failed startup, original mode, uninstall, port cleanup, and absence of external disk dependencies. Never test using another person's private account data.
- [ ] Generate a new SHA-256 checksum with only the final DMG filename; record actual compatibility and test results. Confirm source archive and binary are consistent.
- [ ] Record real clean demonstration if desired: use a demo account/workspace, hide sidebar personal history and profile, capture only app window, review every frame before upload.

## Upload plan

Repository: README.md, assets/, THIRD-PARTY-NOTICES.md, reviewed source, build instructions, applicable LICENSE files, .gitignore. Do not upload private build folders or unreviewed binaries.

Release assets after approval: MAGI-Desktop-v1.0.0-arm64.dmg and matching .sha256. Draft the release first; publish only when all blocking tasks are resolved. No notarization claim.