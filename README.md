# AutoCoder

AutoCoder is a project that automates code generation by connecting GitHub Actions with ChatGPT.
The goal is to let developers describe a feature or a fix in a GitHub Issue and have an automated
workflow send that description to ChatGPT, receive the generated code, and propose it back to the
repository as a pull request that can be reviewed and merged.

## Repository structure

```
AutoCoder/
├── .github/
│   └── workflows/
│       └── main.yml     # GitHub Actions workflow (empty for now)
├── scripts/
│   └── script.sh        # Bash script that talks to the ChatGPT API (empty for now)
└── README.md            # Project description
```

## How it will work

1. A user opens a GitHub Issue describing the code they need.
2. The workflow in `.github/workflows/main.yml` is triggered.
3. The workflow runs `scripts/script.sh`, which sends the prompt to ChatGPT.
4. The generated code is committed to a new branch and a pull request is opened.

This repository is public, so anyone can explore, reuse, and learn from it.
