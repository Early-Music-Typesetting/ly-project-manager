\version "2.24.4"

%{

    Add this line to your file entry

    This script:
    – creates `package.epm.ily` for user-tweakable metadata changes
    – creates `.early` directory for keeping the epm-related routines.

    After initialization, this script refers to the .early routines.

%}

#(use-modules (srfi srfi-19) ;; time
              (ice-9 pretty-print)
              (ice-9 popen)
              (ice-9 textual-ports)
              (ice-9 regex))


#(define (template name)
  "Return template named 'name' and return it as a string.
   The template uses {{ }} moustache-like notation for all
   replacable project data."

  (define (get-path fn)
   (let ((sep file-name-separator-string)
         (dir (dirname (current-filename))))
    (string-append dir sep fn)))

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

#(define* (project:err #:rest strings)
  (ly:error (string-concatenate (append '("\n┌🥀─\n") strings '("\n└🥀─\n")))))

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

#(define (project:parse-lock)
  "Parse content of lock as Scheme alist."
  (eval-string
   (string-append "'" (call-with-input-file ".early/epn-lock.ily" get-string-all))))


#(define (project:package->lock)
  "Convert package '.ily' file to lock's scheme object."
  (let ((header-props (headers-property-alist-chain (list $defaultheader)))
        (port (open-file ".early/epm-lock.ily" "w")))
   ; TO DO 1: throw when value is a procedure or object (that results in string <...>).
   ; TO DO 2: what if there are more headers? Now I simply use "car".
   (pretty-print (car header-props) port)
   (close port))
)


#(define (project:lock->package)
  "Convert lock's scheme object to a LilyPond
   syntax containing package's header."
  ; (project:parse-lock))
  (ly:error "Not implemented: recovering package from lock."))


#(define (project:is-new-version? v-old v-new)
  "Returns:
   - #f if the version is the same.
   - #t if version incremented correctly
   Throws when version incremented incorrectly
   (e.g. diminished or did not reset patch number)."

  (define (version->list str)
   (map string->number (string-split str #\.)))

  (if (string=? v-old v-new) #f
   (let loop ((old (version->list v-old))
              (new (version->list v-new)))
    (when (null? old) (project:err "Early project current version was malformed (must be MAJOR.MINOR.PATCH): " v-old))
    (when (null? new) (project:err "Early project future version was malformed (must be MAJOR.MINOR.PATCH): " v-new))
    (let ((o (car old))
          (n (car new)))
     (cond
      ((> o n) (project:err "New version cannot decrement: is \"" v-old "\" but was meant to be \"" v-new "\"."))
      ((= o n) (loop (cdr old) (cdr new)))
      ((not (= o (1- n))) (project:err "Version must increase incrementally (\"" v-old "\" jumped to \"" v-new "\")."))
      ((not (= 0 (apply + (cdr new)))) (project:err "Increased version must reset all minor version numbers to 0 (\"" v-old "\" can't be followed by \"" v-new "\")."))
      (else #t)))))
)

#(define (project:update)

  ;; If no pm-lock, make it.
  (unless (file-exists? ".early/epm-lock.ily")
   (mkdir ".early")
   (project:package->lock))

  ;; Compare version numbers.
  ;; If everything is correct – publish.
  (let* ((lock-curr-as-str (call-with-input-file ".early/epm-lock.ily" get-string-all))
         (lock-curr (eval-string (string-append "'" lock-curr-as-str)))
         (version-curr (assq-ref lock-curr 'header:ly-project-version))
         (version-future (ly:modules-lookup (list $defaultheader) 'ly-project-version))
         (publishable? (project:is-new-version? version-curr version-future)))

   ; (project:compare-versions)
   (newline)(display version-curr)
   (newline)(display version-future)
   (newline)(display publishable?)

   (when publishable?
    (project:package->lock)
    ;; publish
   )

))


% #(begin
%   (project:rmfile "package.epm.ily")
%   (project:rmfile ".early/epm-lock.ily")
%   (project:rmdir ".early")
% )

% Create package.epm.ily
% (or recreate it if project
% is already initialized).
#(unless (file-exists? "package.epm.ily")
  (cond
   ((file-exists? ".early/epm-lock.ily")
    (project:msg "Recovering early module project...")
    (project:lock->package))
   (else
    (project:msg "Initializing early module project...")
    (project:makefile "package.template.ily" "package.epm.ily"))))

\include "package.epm.ily"

#(project:update)
