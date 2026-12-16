# 🌱 LilyPond Project Manager

An (unofficial) manager aiding your LilyPond  project Git versionining, publishing to remote repositories and distributing releases.

## Requirements

- `🪷LilyPond` >=2.24.4 
- `Git`

## Usage

Below we list the steps of setuping your project.

### 1) Setup your project
> [!tip]
> Files whose names start with "my-" can have any name of your choice. 

> [!important]
> The name of the directory your *entry file* is in will serve as a default name of your project.
```
my-great-project/
├─ ...directories...
├─ ...files...
└─ my-entry-file.ly <-- the file you run with `lilypond`
```

> [!note]
> An *"entry file"* is a file that you are going to use for preparing your project distribution.
> It must have a `.ly` extension (because you run it yourself).

### 2) Initiate git (if not done yet)
```bash
git init # Initiate git (if not done yet)
```
LyPM uses Git:
* to derive information about the author and remote repos (submodules),
* to enhance project publishing features via tags.
### 3) Push to a remote repo of your choice *(optional)*
> [!tip]
> If done before LyPM initialization, information about your remote repo will be automatically added to `package-lypm.ily` 
### 4) Add this repo as submodule
```bash
git submodule add ...
```
### 5) Include LyPM's development kits in your project entry file.
```ly
% my-entry-file.ly (inside `my-great-project` directory)
\version "2.24.4"
\include "ly-project-manager/publish.ily"
% ... <-- other \include files go after.
```
### 6) Run your entry file normally.
```bash
lilypond my-entry-file.ly
```
This will initiate the setup of your early project.

# How LYPM uses LilyPond

In this section I explain a rationale for how various LilyPond features were used to perform versioning, publishing and distributing. It is based on my research of LilyPond docs and source code.

One of the goals of this project is to be as much idiomatic to LilyPond as possible. I hope this paragraph allows for a better critique of this manager's architecture.

I hope such a critique finds its place in future refactors of this codebase, aligning it closer to LilyPond.

Do you think you could have done it better? Please create an issue! Inside, point to the relevant places in LilyPond's docs or source code.

## Header as LYPM metadata host.
LYPM uses `\header { }` as the place to store project-related metadata.

*Rationale 1:* LilyPond allows for custom properties in `\header`. In the source code, custom fields like `doctitle` or `texinfo` are employed.

*Rationale 2:* LilyPond uses `\header` to define metadata for output (e.g. `subject` and `keyword` for PDF output).
