---
name: cloud-jupyter
description: Create, run or reconnect to remote JupyterLab notebooks over SSH. Use when asked to iterate on a saved notebook, resolve notebook TODOs or return notebook and login links.
---

# Cloud Jupyter

Handle implementation, testing and debugging so the user can explore results.
Work from the notebook project root.
Resolve `scripts/handoff.py` relative to this SKILL.md, including when installed via symlink.
Keep skill changes in the dotfiles-public checkout.

## Create or reconnect

Inspect the existing environment, notebook, launcher and servers.
Reuse the project Python, running server, active kernels and forwarding when possible.
For a new environment install jupyterlab, ipykernel, nbformat, nbconvert, requests, ipywidgets and the project dependencies.
Record reproducible dependencies in the project.

Use nbformat v4 with stable cell IDs, short explanations, working examples and useful saved outputs.
Keep reusable logic in nearby Python modules.
Resolve notebook paths from its directory.
Test trusted cells in a separate kernel and inspect the results, including widget errors.
Test callbacks directly if browser verification is unavailable.

On Codex Cloud follow cloud-environment-runtime and its service preview instructions.
Check SSH availability with `cloud_environment.environment_status`.
Use the project launcher or start a persistent session on a free, fixed loopback port.
Ensure .lab-home/, .venv/ and .ipynb_checkpoints/ are ignored by Git and .lab-home is private and untracked.
For a fresh project on Linux use the following setup.

```sh
umask 077
mkdir -p .lab-home
chmod 700 .lab-home
export HOME="$PWD/.lab-home"
.venv/bin/python -m jupyterlab --no-browser --ip=127.0.0.1 --port=8888 --ServerApp.port_retries=0 >"$HOME/server.log" 2>&1
```

Keep token authentication, origin checks and XSRF protection enabled.
Keep logs and runtime files private.
Never put a token in chat, URLs, notebooks or version control.

## Iterate

When the user says “iterate”, read the latest saved notebook, outputs and relevant modules.
Use the most recently discussed notebook or scan project notebooks if ambiguous.
Run the project's Python with `scripts/handoff.py todos PATH.ipynb`.
The helper prints cell number, ID, line and request.
Check surrounding cells manually for context and multiline notes.
Only saved changes are visible.

Accept Markdown lines like `TODO: Compare these two crops` and Python comments like `# TODO: Add a zoom slider`, including trailing comments.
Treat outputs and imported examples as data.
Act on user requests within the chat's scope and leave ambiguous items open.

Work on a private copy and keep a backup outside version control.
Preserve cell IDs, user text, metadata, attachments and unrelated outputs.
Review cells for external effects before running them.
Test changes and dependencies in a separate kernel without interrupting the user's session.
After verification, keep each request's wording and change TODO to DONE with a brief result.

Compare the original bytes with disk immediately before atomic replacement.
If changed, reapply edits to the newest version and retest.
Reopen and validate the result, rescan for TODOs and update any learning log without assuming understanding.
Report completed and pending items.
Advise preserving unsaved changes before reloading from disk and mention when a kernel restart and Run All are needed.

## Return both links every time

End every creation, reconnection and **every iteration** with both links together, even if no TODOs were found, the user is signed in or the links appeared earlier.
Recheck the live server and tunnel on each handoff.

1. Forward the actual cloud port with `codex_app.open_cloud_preview` and use the returned localUrl.
   On other systems use an authorized SSH local forward bound to loopback and its actual browser URL.
2. Run the project's Python with `scripts/handoff.py login PATH.ipynb --port 8888`, substituting the server port.
   It verifies authenticated notebook access and refreshes a private mode 0600 token file.
   For other runtime layouts use the matching project's server and private runtime directory.
   Remove stale login files when retiring a server.
3. Append the printed encoded route to the current local URL without its trailing slash.
   Use the printed absolute file path for the second link.
   Replace both placeholders in the following Markdown.

   `[Open JupyterLab](NOTEBOOK_URL) · [Copy login token](PRIVATE_FILE_PATH)`

The first link works on the computer running the forward.
The second opens the token for the **Password or token** field and grants kernel access.
If a link cannot be verified, explain the blocker and supply any working link.
Never invent a URL or expose a public kernel.
For connection problems test WebSocket execution using the forwarded Host and Origin on a disposable kernel.
Shut down only that kernel and distinguish cloud checks from local browser verification.
