# AutoCoder

AutoCoder is a reusable GitHub Action that turns GitHub Issues into code. When an issue is labeled
with a trigger label (by default `autocoder-bot`), the action reads the issue description, sends it
as a prompt to OpenAI's ChatGPT, saves the generated files in the `autocoder-bot/` directory, commits
them, and opens a pull request so that a human can review and merge the result.

## How it works

1. A user opens an issue that describes the files to generate and adds the trigger label.
2. The workflow calls the AutoCoder composite action.
3. `scripts/script.sh` fetches the issue body through the GitHub API, adds formatting instructions,
   and sends the prompt to the OpenAI Chat Completions API.
4. The response (a JSON object mapping file paths to code) is written to `autocoder-bot/`.
5. The files are uploaded as the `autocoder-artifact` artifact, committed by `autocoder-bot`,
   and a pull request is opened on the `autocoder-branch-<issue number>` branch.

## Inputs

| Input            | Required | Default             | Description                                                        |
|------------------|----------|---------------------|--------------------------------------------------------------------|
| `GITHUB_TOKEN`   | yes      |                     | Token used to read the issue and create the pull request.          |
| `REPOSITORY`     | yes      |                     | Repository in the `owner/name` format.                             |
| `ISSUE_NUMBER`   | yes      |                     | Number of the issue that triggered the workflow.                   |
| `OPENAI_API_KEY` | yes      |                     | OpenAI API key used to call ChatGPT.                               |
| `SCRIPT_PATH`    | no       | `scripts/script.sh` | Script that talks to ChatGPT (workspace first, then action folder). |
| `LABEL`          | no       | `autocoder-bot`     | Label that triggers the action and is added to the pull request.   |

## Outputs

| Output             | Description                                        |
|--------------------|----------------------------------------------------|
| `pull_request_url` | URL of the pull request with the generated code.   |

## Usage

1. Add your OpenAI key as a repository secret named `OPENAI_API_KEY`.
2. In **Settings → Actions → General → Workflow permissions**, select *Read and write permissions*
   and enable *Allow GitHub Actions to create and approve pull requests*.
3. Create the trigger label (e.g. `autocoder-bot`) in your repository.
4. Add the workflow below as `.github/workflows/autocoder.yml`:

```yaml
name: AutoCoder

on:
  issues:
    types: [opened, reopened, labeled]

permissions:
  contents: write
  pull-requests: write
  issues: write

jobs:
  generate_code:
    if: contains(github.event.issue.labels.*.name, 'autocoder-bot')
    runs-on: ubuntu-latest
    steps:
      - name: Checkout
        uses: actions/checkout@v5

      - name: AutoCoder
        uses: makicodes22/AutoCoder@v1
        with:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          REPOSITORY: ${{ github.repository }}
          ISSUE_NUMBER: ${{ github.event.issue.number }}
          OPENAI_API_KEY: ${{ secrets.OPENAI_API_KEY }}
          LABEL: autocoder-bot
```

## Writing a good issue

The issue body is the prompt. Name every file you expect, describe what each one should contain,
and list constraints such as the language version, libraries, and coding style. The more precise
the description, the better the generated code.

## Repository structure

```
AutoCoder/
├── .github/workflows/main.yml   # Workflow that uses this action on issue events
├── scripts/script.sh            # Script that sends the issue to ChatGPT and saves the files
├── action.yml                   # Composite action metadata
└── README.md                    # This documentation
```
