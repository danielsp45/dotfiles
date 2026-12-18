---
description: Commit the code in the current branch (e.g. "commit all of the staged files in one or more commits")
agent: build
model: openai/gpt-6.2-sol-ultrafast
subagent: false
---
Create commits for the requested changes in the current branch specified by the user's request: $ARGUMENTS
- Follow the conventional commits specification
- Keep the commit description 
- Don't sign the commits with the model co-authorship
