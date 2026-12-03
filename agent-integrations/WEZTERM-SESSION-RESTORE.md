# WezTerm session restore specification

## Purpose

When WezTerm restores tabs with resurrect.wezterm, each pane that was running an interactive agent session should resume that exact session.
The working directory alone is not enough because several panes often share a directory.
This repo owns the WezTerm side in [`../wezterm/wezterm.lua`](../wezterm/wezterm.lua); the harness side is an adapter built per this specification.

## Contract

Whenever an interactive session starts or is replaced (new, resume, fork, reload), set the WezTerm user variable `pi_session` to a value that resumes the session, using OSC 1337 `SetUserVar` with a base64-encoded value.
For pi, the value is the session file path, and the WezTerm config runs `pi --session <value>` on restore.
For another harness, extend the restore hook in `wezterm.lua` with that harness's resume command and its own user variable.
Clear the variable when the session exits, so a shell left in the pane is not restored as an agent.
Only emit the sequence inside WezTerm (`WEZTERM_PANE` is set) and in interactive mode; print and RPC output must stay clean.

## Acceptance checks

1. In a pi pane, run `/reload`, press `Cmd+Shift+S`, and confirm the saved workspace JSON has that pane's `pi_session`.
2. Quit WezTerm, reopen it, press `Cmd+Shift+L`, and confirm each pi pane resumes its own session.
3. `pi -p "reply ok"` prints no escape sequences.

## Limitations

tmux does not pass the sequence through without passthrough configuration, so agents inside tmux are not tagged.
Panes saved before the integration was installed restore with resurrect's default behavior.
