# 🌱 Early Project Manager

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
EPM uses Git:
* to derive information about the author and remote repos that are going to be included in the project's `config.epm.ily` file.
* to enhance project publishing features via `lilypond early-project-manager/publish.ly` script (TO DO: check?).
### 3) Push to a remote repo of your choice *(optional)*
> [!tip]
> If done before `early-project-manager` setup, information about your remote repo will be automatically added to `config.epm.ily` 
### 4) Add this repo as submodule
```bash
git submodule add ...
```
### 5) Include `early-project-manager`'s development kits in your project entry file.
```ly
% my-entry-file.ly (inside `my-great-project` directory)
\version "2.24.4"
\include "early-project-manager/module.ily"
% ... <-- other \include files go after.
```
### 6) Run your entry file normally.
```bash
lilypond my-entry-file.ly
```
This will initiate the setup of your early project.
