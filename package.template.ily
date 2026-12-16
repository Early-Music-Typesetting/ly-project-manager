\version "{{(lilypond-version)}}"
\header {

    author = {{(lypm:git-config "user.name")}}
    subject = "My LilyPond project."
    keywords = #'(lilypond)
    creationDate = "{{(date->string (current-date))}}"

    %
    %   A (unique) name of the package.
    %
    lypm-name = "{{(basename (getcwd))}}"

    %
    %   A version of the package.
    %   * INCREMENT TO PUBLISH *
    %
    lypm-version = "0.0.0"

    %
    %
    %
    lypm-publish = #'(
        (git-exists? . (assert? "git rev-parse --show-toplevel" "Git repository has not been initialized."))
        (has-committed? . (empty? "git diff HEAD --name-only" "Some changes were not commited." "Cannot run script."))
        (tests-passing? . "echo Test result verification not yet implemented.")
        (remote-exists? . (empty? "git remote -v" . "Remote repository not set." "Cannot run script."))
        (tag-exists? . (empty? "git tag -l v\"$LYPM_VERSION\"" "The tag is already set." "Cannot run script."))
        (remote-responds? . (assert? "git ls-remote" "Remote repsitory does not respond."))
        (tag-add! . "git tag -a v\"$LYPM_VERSION\"")
        (push! . "git push && git push origin tag v\"$LYPM_VERSION\"")
    )

    %{

        1) I'm on "develop" branch.
        2) I run "lilypond main.ly"
        3) package.ily updates.
        4) if version has changed... attempt to publish!
        ________________________________________________

        * PREPARE *:

        1) Run tests — TO DO !!!

        1) Assert that:

        —   1) git exists
               [ IF NOT -> throw. ]

        —   2) all changes have been commited
               [ IF NOT -> throw. ]

                `git diff --cached`

        –   3) tag for this version does not yet exist
               [ IF NOT -> throw ]

        2) Create tag

            `git tag VERSION -a`

        * PUBLISH *:

        3) remote exists
           [ IF NOT -> inform that no remote repo is set. ]

            `git remote -v`

        4) remote responds
           [ IF NOT -> throw ]

            `git ls-remote`

        PUBLISH - tag:

        1) Tag current commit.

            `git tag VERSION -a`

        1) Push to repo WITH tags

            `git push`

        3) Push to repo WITH tags.

            `git push && git push origin tag VERSION`



    % %}

    %
    %   A short description of the project.
    %
    lypm-description = "My awesome project."

    %
    %   Type of the project.
    %   ! can be: 'module' or 'project' !
    %
    lypm-type = "module"

    %
    %   The main remote repository where this project is hosted.
    %   NOTE: currently, only git-based remote repos are supported.
    %
    lypm-repository = {{(lypm:git-config "remote.origin.url")}}

    %
    %  A URL (or other contact) where bugs or issues can be reported.
    %
    lypm-bugs = ""

    %
    %   A URL to the project's homepage.
    %   Example: "https://github.com/early/example#readme"
    %
    lypm-homepage = ""

    %
    %  URL with details for funding.
    %
    lypm-funding = ""

    %
    %  How to contact the developer (e.g. via email).
    %
    lypm-contact = {{(lypm:git-config "user.email")}}

}
