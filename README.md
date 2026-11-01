# Dev skills

Development skills for Claude Code, packaged as a plugin.

| skill | what it does |
|---|---|
| [aseprite-pixel-art](skills/aseprite-pixel-art/SKILL.md) | Pixel-art sprites and animations via headless Aseprite Lua, held to a project design doc with automated style checks and canon comparison. Requires Aseprite ≥ 1.3 and bash (Git Bash on Windows). |
| [godot-csharp](skills/godot-csharp/SKILL.md) | Build and verify 2D Godot .NET games in C# from the command line: failure checks, hand-written scenes, API lookup, tests and frame capture. Requires Godot 4 .NET (verified on 4.7.2), .NET 8 SDK and bash. |
| [aseprite-to-godot](skills/aseprite-to-godot/SKILL.md) | Turn Aseprite files into Godot SpriteFrames, keeping tags, timing and playback direction. Requires both skills above. |
| [lab](skills/lab/SKILL.md) | Explore a design with the owner before it's ready for shape: enumerate systems and how they interact, choose how deep each goes, and build and review small throwaway experiments. Keeps a system catalog, interaction matrix and topic journals across sessions. |
| [shape](skills/shape/SKILL.md) | Turn what you want, from one change to a brain dump for a whole project, into an agreed design, an ordered roadmap of milestones, and testable GitHub issues for the next one. Rework the plan or existing issues whenever your picture changes. Requires `gh`. |
| [run-milestone](skills/run-milestone/SKILL.md) | Work through a milestone issue by issue without you, then open one PR for you to review. Run it with `/loop`. |
| [work-issue](skills/work-issue/SKILL.md) | Build one issue to a PR: acceptance tests first and locked, then implementation, then a fixed-rule merge gate. |
| [verify-pr](skills/verify-pr/SKILL.md) | Check a PR against its issue in a fresh context and record a verdict for the gate. |

## Install

```
/plugin marketplace add drew-flowers/dev-skills
/plugin install dev-skills@dev-skills
```
