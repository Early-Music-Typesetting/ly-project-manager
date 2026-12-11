\version "2.24.4"

%{

    Add this line to your file entry

    This script:
    – creates `package.epm.ily` for user-tweakable metadata changes
    – creates `.early` directory for keeping the epm-related routines.

    After initialization, this script refers to the .early routines.

%}

#(use-modules (ice-9 popen)
              (ice-9 textual-ports)
              (ice-9 regex))


#(define (template name)
  "Return template named 'name' and return it as a string.
   The template uses {{ }} moustache-like notation for all
   replacable project data."

  (define (get-path fn)
   (let ((sep file-name-separator-string)
         (dir (dirname (current-filename)))
         (ext ".template.ily")) ;;;;;;
    (string-append dir sep fn ext)))

  (define (remove-comments str)
   (regexp-substitute/global #f
    "%%\\{\\{ [^\n]+\n" str
    'pre "" 'post))

  (define (resolve-moustache str)
   (regexp-substitute/global #f
    "\\{\\{([^\\}]{2,}+)\\}\\}" str
    'pre (lambda (m) (eval-string (match:substring m 1))) 'post))

  (resolve-moustache
   (remove-comments
    (call-with-input-file (get-path name) get-string-all)))

)







#(define (project:msg str)
  (display (string-append "\n🌱 " str)))


#(define (project:rmfile path)
  (when (file-exists? path)
   (delete-file path)))


#(define (project:rmdir path)
  (when (file-exists? path)
   (rmdir path)))


#(define (project:makefile templatename path)
  "Generate a file at 'path' from a named template."
  (let ((temp (template templatename))
        (module-port (open-file path "a")))
   (display temp module-port)
   (close module-port)))

#(define (project:system cmd)
  "Perform a command and capture output."
  (let* ((port (open-input-pipe cmd))
         (str (get-string-all port)))
   (close-pipe port)
   str))


% #(define (project:version-current)
%   "Get current version (stored in .early)."
%   (display (assq-ref early:MODULE 'version)))
%
% #(define (project:compare-versions)
%   (project:version-current))
%

#(define (git-config:get key)
  "Find git config info by name. Somewhat gimmicky.
   PROBLEM: stderr is not caught by port inside project:system."
  (let ((str (project:system (string-append "git config --get " key))))
   (regexp-substitute/global #f "\n"
    (string-append "\"" str "\"") 'pre "" 'post)))

% #(define (project:uuid)
%   "Generate a unique ID string for the project."
%   (let ((time (gettimeofday)))
%    (string-append
%     (number->string (car time)) "-"
%     (number->string (cdr time)) "-"
%     (number->string (random 1000000000)))))


#(define (project:init)
  ;; Clean up (TO BE REMOVED)
  (project:rmfile "package.epm.ily")
  (project:rmfile ".early/index.ily")
  (project:rmfile ".early/MODULE.ily")
  (project:rmdir ".early")
  ;; Initialize module project.
  (project:msg "Creating early module project...")
  (project:makefile "module-package" "package.epm.ily") ;; Editable by user.
  (mkdir ".early")
  (project:makefile "index" ".early/index.ily") ;; handling module-related process (e.g. publishing)
  (project:makefile "module-package" ".early/MODULE.ily") ;; used later for publishing (e.g. checking the correct version).
)

% #(unless (file-exists? ".early") (project:init))
#(project:init)

\include ".early/index.ily"

% #(when (project:compare-versions) (project:publish))
