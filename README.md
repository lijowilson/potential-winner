# Room Makeover for iPhone

Phase 1 is in feasibility testing. Build 0.3.1 uses the on-device Apple image model for photo validation and includes a Debug-only Cloudflare layout preview. Debug reanalysis can compare the Apple model with Vision. Guidance and shopping follow the feasibility gate. The first proposed experience takes one living-room photo from Photos, checks that the space is visible, and suggests changes using existing furniture before offering optional IKEA Australia and Kmart Australia products.

- [Architecture and feasibility](docs/architecture/README.md)
- [Market analysis](docs/research/market.md)
- [MVP backlog](docs/mvp.md)
- [Milestones and approvals](docs/phase-1.md)
- [Agent workflow](AGENTS.md)
- [Version history](CHANGELOG.md)

Initial test device: iPhone 15 Pro Max. The native build is planned for Xcode on macOS and simulator CI on GitHub Actions.

[Run the feasibility build on an iPhone](docs/feasibility.md).

[Deploy the optional Cloudflare image-editing prototype](room-makeover-worker/README.md).
