\version "{{(lilypond-version)}}"
\header {

    %{
        Output file properties
    %}

    author = {{(lypm:git-config "user.name")}}

    subject = "LilyPond module."
    keywords = #'(ly-package)
    creationDate = "{{(date->string (current-date))}}"

    %{
        LY-PROJECT PROPERTIES
    %}

    %
    %   A (unique) name of the package.
    %
    ly-project-name = "{{(basename (getcwd))}}"
    %
    %   A version of the package.
    %   ! increment it when publishing. !
    %
    ly-project-version = "0.0.0"
    %
    %   A short description of the project.
    %
    ly-project-description = "My awesome project."
    %
    %   Type of the project.
    %   ! can be: 'module' or 'project' !
    %
    ly-project-type = "module"
    %
    %   The main remote repository where this project is hosted.
    %   NOTE: currently, only git-based remote repos are supported.
    %
    ly-project-repository = {{(lypm:git-config "remote.origin.url")}}
    %
    %  A URL (or other contact) where bugs or issues can be reported.
    %
    ly-project-bugs = ""
    %
    %   A URL to the project's homepage.
    %   Example: "https://github.com/early/example#readme"
    %
    ly-project-homepage = ""
    %
    %  URL with details for funding.
    %
    ly-project-funding = ""
    %
    %  How to contact the developer (e.g. via email).
    %
    ly-project-contact = {{(lypm:git-config "user.email")}}
}
