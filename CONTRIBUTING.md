# Contributing to TrustCue

Thanks for helping make scam awareness more accessible. Contributions of code, documentation, translations, and usability findings are all welcome.

## Branches

| Branch | Work on it when you change |
| :--- | :--- |
| `frontend` | The Flutter app in `frontend/`, or project docs in `docs/` |
| `backend` | The FastAPI service in `backend/` or its Render deployment files |
| `database` | Migrations, RLS policies, or SQL tests in `database/` |
| `main` | Integrated releases only; changes arrive by merging the branches above |

## Before you open a pull request

Run the checks for the part you changed:

```bash
# frontend/
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze --no-pub
flutter test --no-pub

# backend/ (from the repository root)
ruff check backend/src backend/tests
python -m openapi_spec_validator backend/contracts/openapi.yaml
pytest backend/tests

# database/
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
