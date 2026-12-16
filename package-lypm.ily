\version "2.24.4"
\header {

    author = "Artur J. Dobija"
    subject = "Utility for LilyPond projects' versioning, publishing and distributing"
    keywords = #'(lilypond package-manager)
    creationDate = "Tue Dec 15 15:42:30+0100 2026"

    %
    %   A (unique) name of the package.
    %
    lypm-name = "ly-project-manager"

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
        (remote-exists? . (empty? "git remote -v" "Remote repository not set." "Cannot run script."))
        (tag-exists? . (empty? "git tag -l v\"$LYPM_VERSION\"" "The tag is already set." "Cannot run script."))
        (remote-responds? . (assert? "git ls-remote" "Remote repsitory does not respond."))
        (tag-add! . "git tag -a v\"$LYPM_VERSION\"")
        (push! . "git push && git push origin tag v\"$LYPM_VERSION\"")
    )

    %
    %   A short description of the project.
    %
    lypm-description = "Manager for project versioning, publishing and distributing written entirely in LilyPond' Guile Scheme."

    %
    %   Type of the project.
    %   ! can be: 'module' or 'project' !
    %
    lypm-type = "module"

    %
    %   The main remote repository where this project is hosted.
    %   NOTE: currently, only git-based remote repos are supported.
    %
    lypm-repository = "https://github.com/Early-Music-Typesetting/ly-project-manager.git"

    %
    %  A URL (or other contact) where bugs or issues can be reported.
    %
    lypm-bugs = "https://github.com/Early-Music-Typesetting/ly-project-manager/issues"

    %
    %   A URL to the project's homepage.
    %   Example: "https://github.com/early/example#readme"
    %
    lypm-homepage = "https://github.com/Early-Music-Typesetting/ly-project-manager"
    %
    %  URL with details for funding.
    %
    lypm-funding = ""

    %
    %  How to contact the developer (e.g. via email).
    %
    lypm-contact = "chanted.studio@arturdobija.com"

}
