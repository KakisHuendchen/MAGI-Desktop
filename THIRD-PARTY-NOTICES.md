# Third-party notices — release preparation

## 1.1 source preview

The `desktop/` directory includes a geometric M mark in `src/mark.svg`. The default build references a local Node.js 26 runtime. No Node.js, ChatGPT, or monitoring binaries are committed. Optional helpers include `macmon`, `media-control` and `audiotee`. Review the specific version, license and notices of each locally supplied dependency before distributing a build. The earlier package and artwork notes below remain applicable to the historical previews.

## Bundled runtime in the local test installer

- Node.js v26.13.0: https://github.com/nodejs/node
- License: https://github.com/nodejs/node/blob/v26.13.0/LICENSE
- Include the complete original Node.js LICENSE with every redistributed runtime, including its third-party notices. Verify the exact version and hashes again after rebuilding.

## Technical references and acknowledgments

- https://github.com/frankxxxxue/Codex_Skin
- https://github.com/charmber/codex-skin
- https://github.com/Finderchangchang/codex-autoskin

These are references from early development, not an assertion that the final runtime directly imports any of them. Audit final source for reused code, identify upstream commits and retain applicable copyright and license texts. Acknowledgment alone is not a license.

## Artwork and names

The personal test build includes an existing NERV SVG and may contain embedded equivalents in the theme engine. Neither the SVG nor an embedded copy is cleared for public redistribution by this kit. Use a licensed replacement or obtain permission and comply with applicable terms. Audit app icons, UI text, demo media and source files as well as assets. The demonstration GIF here uses a newly drawn geometric placeholder, not the original NERV emblem.

Evangelion, NERV, MAGI, EVA-02 and OpenAI/ChatGPT marks belong to their respective rights holders. Refer to the relevant guidelines and terms; do not imply endorsement or grant third-party rights.