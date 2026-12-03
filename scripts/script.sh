#!/bin/bash

# Exit immediately if a command exits with a non-zero status.
set -e

# log every command
set -x

# Get inputs from the environment
GITHUB_TOKEN="$1"
REPOSITORY="$2"
ISSUE_NUMBER="$3"
LLM_API_KEY="$4"   # token for the LLM API (GitHub Models accepts the workflow's GITHUB_TOKEN)

# LLM endpoint: GitHub Models (free, OpenAI-compatible API)
LLM_API_URL="https://models.github.ai/inference/chat/completions"
LLM_MODEL="openai/gpt-4o-mini"

# Function to fetch issue details from GitHub API
fetch_issue_details() {
    curl -s -H "Authorization: token $GITHUB_TOKEN" \
         "https://api.github.com/repos/$REPOSITORY/issues/$ISSUE_NUMBER"
}

# Function to send prompt to the ChatGPT model (via GitHub Models, OpenAI-compatible API)
send_prompt_to_chatgpt() {
curl -s -L -X POST "$LLM_API_URL" \
    -w "\nHTTP_STATUS:%{http_code}" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28" \
    -H "Authorization: Bearer $LLM_API_KEY" \
    -H "Content-Type: application/json" \
    -d "{\"model\": \"$LLM_MODEL\", \"messages\": $MESSAGES_JSON, \"max_tokens\": 4000, \"response_format\": {\"type\": \"json_object\"}}"
}


# Function to save code snippet to file
save_to_file() {
    #  the script will save the code snippets to files in a directory named "autocoder-bot" with the filename specified in the JSON object.
    local filename="autocoder-bot/$1"
    local code_snippet="$2"

    mkdir -p "$(dirname "$filename")"
    echo -e "$code_snippet" > "$filename"
    echo "The code has been written to $filename"
}

# Fetch and process issue details
RESPONSE=$(fetch_issue_details)
ISSUE_BODY=$(echo "$RESPONSE" | jq -r .body)

if [[ -z "$ISSUE_BODY" ]]; then
    echo 'Issue body is empty or not found in the response.'
    exit 1
fi

# Define clear, additional instructions for GPT regarding the response format
INSTRUCTIONS="Based on the description below, please generate a JSON object where the keys represent file paths and the values are the corresponding code snippets for a production-ready application. The response should be a valid strictly JSON object without any additional formatting, markdown, or characters outside the JSON structure."

# Combine the instructions with the issue body to form the full prompt
FULL_PROMPT="$INSTRUCTIONS"$'\n\n'"$ISSUE_BODY"

# Prepare the messages array for the ChatGPT API, including the instructions
MESSAGES_JSON=$(jq -n --arg body "$FULL_PROMPT" '[{"role": "user", "content": $body}]')

# Send the prompt to the ChatGPT model
RAW_RESPONSE=$(send_prompt_to_chatgpt)
HTTP_STATUS=$(printf '%s' "$RAW_RESPONSE" | sed -n 's/^HTTP_STATUS://p' | tail -n 1)
RESPONSE=$(printf '%s' "$RAW_RESPONSE" | sed '/^HTTP_STATUS:/d')
echo "LLM API HTTP status: $HTTP_STATUS"

if [[ -z "$RESPONSE" ]]; then
    echo "No response received from the LLM API."
    exit 1
fi

# Stop with a readable message if the LLM API returned an error
API_ERROR=$(echo "$RESPONSE" | jq -r '.error.message // .error.code // .message // empty' 2> /dev/null || true)
if [[ -n "$API_ERROR" ]]; then
    echo "LLM API error: $API_ERROR"
    exit 1
fi

# Extract the JSON dictionary from the response
# Make sure that the extracted content is valid JSON
CONTENT=$(echo "$RESPONSE" | jq -r '.choices[0].message.content // empty' 2> /dev/null || true)
FINISH_REASON=$(echo "$RESPONSE" | jq -r '.choices[0].finish_reason // empty' 2> /dev/null || true)

# Strip markdown code fences (```json ... ```) in case the model added them
CONTENT=$(printf '%s\n' "$CONTENT" | sed -e '/^[[:space:]]*```/d')

FILES_JSON=$(printf '%s' "$CONTENT" | jq -e 'if type == "object" then . else error("not an object") end' 2> /dev/null || true)

# Some models wrap the files in an extra key, e.g. {"files": {...}}
if [[ -n "$FILES_JSON" ]] && [[ $(echo "$FILES_JSON" | jq 'length') -eq 1 ]] && [[ $(echo "$FILES_JSON" | jq -r 'to_entries[0].value | type') == "object" ]]; then
    FILES_JSON=$(echo "$FILES_JSON" | jq 'to_entries[0].value')
fi

if [[ -z "$FILES_JSON" ]]; then
    echo "No valid JSON dictionary found in the response or the response was not valid JSON. Please rerun the job."
    echo "Finish reason: $FINISH_REASON"
    echo "Raw model output:"
    printf '%s\n' "$CONTENT"
    echo "Raw API response:"
    echo "$RESPONSE"
    exit 1
fi

# Iterate over each key-value pair in the JSON dictionary
for key in $(echo "$FILES_JSON" | jq -r 'keys[]'); do
    FILENAME=$key
    CODE_SNIPPET=$(echo "$FILES_JSON" | jq -r --arg key "$key" '.[$key]')
    CODE_SNIPPET=$(echo "$CODE_SNIPPET" | sed 's/\r$//') # Normalize line endings
    save_to_file "$FILENAME" "$CODE_SNIPPET"
done

echo "All files have been processed successfully."