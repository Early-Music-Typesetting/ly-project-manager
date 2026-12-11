%%{{ Modelled after NPM.
%%{{ https://docs.npmjs.com/cli/v12/configuring-npm/package-json
%%{{ TO CONSIDER: os, libc, devEngines, workspaces,
%%{{ TO CONSIDER: licence, overrides, publishConfig, files, exports, main, browser, bin, directories, gyp, scripts, dependencies, devDependencies, peerDependencies, peerDependenciesMeta, bundleDependencies, optionalDependencies, packageExtensions
\version "{{(lilypond-version)}}"

#(define early:MODULE

  '(;;
    ;; A (unique) name of the package.
    ;;
    (name . {{(basename (getcwd))}})
    ;;
    ;; A version of the package.
    ;; – increment it when publishing.
    ;;
    (version . 0.0.0)
    ;;
    ;; A short description of the project.
    ;;
    (description . "My 🌺Early module.")
    ;;
    ;; Type of the Early Project.
    ;; – can be: 'module' or 'project'
    ;;
    (type . module)
    ;;
    ;; The main remote repository where this project is hosted.
    ;; NOTE: currently, only git-based remote repos are supported.
    ;;
    (repository . ((type . git)
                   (url . {{(git-config:get "remote.origin.url")}})
                   (directory . "")))
    ;;
    ;; A URL to the project's homepage.
    ;; Example: "https://github.com/early/example#readme"
    ;;
    (homepage . "") ; "https://github.com/early/example#readme"
    ;;
    ;; A URL (and/or email) where bugs or issues can be reported.
    ;;
    (bugs . ((url . {{(regexp-substitute/global #f "[.]git" (git-config:get "remote.origin.url") 'pre "/issues" 'post)}})
             (email . "")))
    ;;
    ;; A list of keywords describing the key concepts of the project.
    ;;
    (keywords . (early))
    ;;
    ;; The original author of the project.
    ;;
    (author . ((name . {{(git-config:get "user.name")}})
               (email . {{(git-config:get "user.email")}})
               (url . "")))
    ;;
    ;; A list of people who already contributed to the project.
    ;;
    (contributors . (
     ((name . {{(git-config:get "user.name")}})
      (email . {{(git-config:get "user.email")}})
      (url . ""))
    ))
    ;;
    ;; A list of people actively maintaining the package.
    ;;
    (maintainers . (
     ((name . {{(git-config:get "user.name")}})
      (email . {{(git-config:get "user.email")}})
      (url . ""))
    ))
    ;;
    ;; Details for funding.
    ;;
    (funding . ((type . individual) ; Patreon, buycoffie etc.
                (url . "")))
    ;;
    ;; Software required for this package to work.
    ;;
    (engines . ((lilypond . >=2.24.4)
                (early . "")))
    ;;
    ;; Is this package publicly available?
    ;;
    (private . #t)
))
