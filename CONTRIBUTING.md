# Contributing to TrustCue

Thanks for helping make scam awareness more accessible. Contributions of mobile code, database migrations/tests, documentation, translations, and usability findings are all welcome.

For the standalone FastAPI backend service, please open pull requests in [`muhammadtaimoorajmal/trustcue-backend`](https://github.com/muhammadtaimoorajmal/trustcue-backend).

## Repository layout

This repository uses a single `main` branch containing the Flutter Android application (`frontend/`), PostgreSQL migrations, RLS policies, SQL regression suites & MariaDB mirror (`database/`), and project documentation (`docs/`).

## Before you open a pull request

Run the checks for the part you changed:

```bash
# frontend/
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub

# database/ (from repository root)
python -m unittest discover database/tests
```

## Ground rules

- **Privacy first.** Never add code that uploads message text, screenshots, or excerpts without an explicit user action, and never log personal data.
- **Indicators, not verdicts.** Do not claim a message is guaranteed safe or fraudulent, and do not invent probability scores.
- **No secrets.** Keys belong in local `.env` files or `--dart-define-from-file` configs, which are ignored by Git.
- **Accessibility.** New screens must work with TalkBack, at 200% text size, in high contrast, and in Urdu (right to left).
- Use [Conventional Commits](https://www.conventionalcommits.org/) such as `feat(input): …` or `fix(sync): …`.

## Reporting bugs and usability problems

Open an issue with the bug report form. Usability problems count as bugs. Please use synthetic examples only; never paste a real message that contains someone's personal details.

By contributing you agree that your work is released under the [MIT License](LICENSE) and that you will follow the [Code of Conduct](CODE_OF_CONDUCT.md).
