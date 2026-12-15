\version "{{(lilypond-version)}}"
\header {

    %{
        Output file properties
    %}

    author = {{(lypm:git-config "user.name")}}

    subject = "My LilyPond project."
    keywords = #'(lilypond)
    creationDate = "{{(date->string (current-date))}}"

    %{
        LY-PROJECT PROPERTIES
    %}

    %
    %   A (unique) name of the package.
    %
    lypm-name = "{{(basename (getcwd))}}"
    %
    %   A version of the package.
    %   ! increment it when publishing. !
    %
    lypm-version = "0.0.0"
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
