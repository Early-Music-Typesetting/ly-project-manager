\version "2.24.4"


#(use-modules (srfi srfi-19) ;; time
              (ice-9 pretty-print)
              (ice-9 popen)
              (ice-9 textual-ports)
              (ice-9 regex))

%% TO DO: move it into a separate module!
#(use-modules (srfi srfi-64))


#(define (lypm:template template-path)
  "Return template by path and return it as a string.
   The template uses {{ }} moustache-like notation for all
   replacable project data."

  (define (get-path fn)
   (let ((sep file-name-separator-string)
         (dir (dirname (current-filename))))
    (string-append dir sep fn)))

  (define file (call-with-input-file (get-path template-path) get-string-all))

  (regexp-substitute/global #f
   "\\{\\{([^\\}]{2,}+)\\}\\}"
   file 'pre
   (lambda (m) (eval-string (match:substring m 1))) 'post)

)

%% TO DO: move srfi-64 to lilypond like this:
% \testBegin "lypm:template"
%  \testEqual
% \testEnd "lypm:template"

#(test-begin "lypm:template" 1)
 % TO DO: change stub's file content to: "1 {{(+ 1 1)}} {3} {{{4}}}"
 % and the expected result to: "1 2 {3} {{4}}\n"
 % Do it AFTER refactoring regex to ly:regex.
 #(test-equal "Moustache resolves and evaluates scheme code." "1 2 {3}\n" (lypm:template "tests/stubs/moustache-resolves.template"))
#(test-end "lypm:template")


#(define (lypm:system cmd)
  "Perform a command and capture output."
  (let* ((port (open-input-pipe cmd))
         (str (get-string-all port)))
   (close-pipe port)
   str))

#(test-begin "lypm:system" 1)
 #(test-equal "Terminal responds." "test\n" (lypm:system "echo test"))
#(test-end "lypm:system")


%% TO DO: this code should be extracted to some "utils".
#(define* (lypm-utils:format emoji #:rest strings)

  (define WIDTH (or (string->number (string-delete #\newline (lypm:system "tput cols"))) 80)) ;; Currently supporting only UNIX.
  (define TEXT (string-concatenate strings))
  (define MARGIN (make-string (+ 2 (string-length emoji)) #\space))
  (define W (- WIDTH (string-length MARGIN)))

  (define (fill-lines char lines)
   (when (null? lines) (set! lines '(())))
   (cond
    ((char=? char #\newline) (cons '() lines))
    ((< (length (car lines)) W)
     (cons (cons char (car lines))
           (cdr lines)))
    ((char=? char #\space) (cons '() lines))
     (else (cons (list char) lines))))

  (define (line->string line)
   (string-reverse (string-append MARGIN "\n" (list->string line))))

  (string-append emoji " "
   (string-concatenate
    (map line->string
     (reverse (fold fill-lines '() (string->list TEXT)))))))

#(test-begin "lypm-utils:format" 1)
 #(let ((lypm-utils:format-TEST-STR-SIMPLE (make-string 1000 #\a)))
   (test-equal "Correct linebreak" (string-append "🌱 " lypm-utils:format-TEST-STR-SIMPLE)
    ;; Format and then return inserted spaces by hand.
    (regexp-substitute/global #f "\n   "
     (lypm-utils:format "🌱" lypm-utils:format-TEST-STR-SIMPLE) 'pre
     "" 'post)))
%% TO DO: more tests for each subroutine:
%% – removal of space after linebreak
#(test-end "lypm-utils:format")


#(define* (lypm:msg #:rest strings)
  (ly:message (string-append (apply lypm-utils:format (cons "🌱" strings)) "\n")))


#(define* (lypm:err #:rest strings)
  (error (string-append "\n" (apply lypm-utils:format (cons "🥀" strings)))))


#(define (lypm:makefile templatename path)
  "Generate a file at 'path' from a named template."
  (let ((temp (lypm:template templatename))
        (module-port (open-file path "a")))
   (display temp module-port)
   (close module-port)))

#(test-begin "lypm:makefile")
  #(test-assert "File created from template."
    (let ((fn "TEST_STUB_LYPM_MAKEFILE.ily"))
     (lypm:makefile "package-lypm.ily" fn)
     (delete-file fn)
     #t))
#(test-end "lypm:makefile")


#(define (lypm:git-config config)
  "Find git config info by name. Return a _raw_ string (supplied with parentheses)."
  ;; Note: parentheses are yoused inside templates.
  (let ((str (lypm:system (string-append "git config --get " config))))
   (regexp-substitute/global #f "\n"
    (string-append "\"" str "\"") 'pre "" 'post)))

#(test-begin "lypm:git-config")
  #(test-equal "Adds parentheses and removes trailing newline." "\"origin\"" (lypm:git-config "branch.main.remote"))
#(test-end "lypm:git-config")


#(define (lypm:is-new-version? v-old v-new)
  "Returns:
   - #f if the version is the same.
   - #t if version incremented correctly
   Throws when version incremented incorrectly
   (e.g. diminished or did not reset patch number)."

  (define (version->list str)
   (map string->number (string-split str #\.)))

  (cond
   ((not v-old) #t)
   ((string=? v-old v-new) #f)
   (else
     (let loop ((old (version->list v-old))
                (new (version->list v-new)))
      (when (null? old) (lypm:err "Early project current version was malformed (must be MAJOR.MINOR.PATCH): " v-old))
      (when (null? new) (lypm:err "Early project future version was malformed (must be MAJOR.MINOR.PATCH): " v-new))
      (let ((o (car old))
            (n (car new)))
       (cond
        ((> o n) (lypm:err "New version cannot decrement: is \"" v-old "\" but was meant to be \"" v-new "\"."))
        ((= o n) (loop (cdr old) (cdr new)))
        ((not (= o (1- n))) (lypm:err "Version must increase incrementally (\"" v-old "\" jumped to \"" v-new "\")."))
        ((not (= 0 (apply + (cdr new)))) (lypm:err "Increased version must reset all minor version numbers to 0 (\"" v-old "\" can't be followed by \"" v-new "\")."))
        (else #t))))))
)

#(test-begin "lypm:is-new-version?")
  #(test-group "Basic behaviour."
    (test-equal "False on no version change." #f (lypm:is-new-version?  "1.1.1" "1.1.1"))
    (test-equal "True if patch number incremented correctly" #t (lypm:is-new-version?  "1.1.1" "1.1.2"))
    (test-equal "True if minor number incremented correclty" #t (lypm:is-new-version?  "1.1.1" "1.2.0"))
    (test-equal "True if major number incremented correclty" #t (lypm:is-new-version?  "1.1.1" "2.0.0")))
   #(test-group "Incorrect version."
     (map (lambda (test)
           (test-error (car test)
            (lypm:is-new-version?  "1.1.1" (cdr test))))
      '(("Decremented patch number" . "1.1.0")
        ("Decremented minor number" . "1.0.1")
        ("Decremented major number" . "0.1.1")
        ("Patch number not reseted" . "1.2.1")
        ("Major number not reseted" . "2.0.1")
        ("Major number not reseted" . "2.1.0")
        ("Major number not reseted" . "2.1.1")
        ("Too short" . "1.1")
        ("Too long" . "1.1.1.1")
       )
    ))
#(test-end "lypm:is-new-version?")


#(define (lypm:header field)
  (ly:modules-lookup (list $defaultheader) field)
)


#(define (lypm:last-versioned)
  "Get the last version of your project
   (from project's git tags, where it takes
   a form of 'v\\d+.\\d+.\\d+' pattern).
   Outputs:
   – version (with 'v' removed): e.g. 0.0.0
   – #f if no version was defined yet."
  (let* ((last-tag (lypm:system "git describe --abbrev=0 || printf \"none\""))
         (version-matched (string-match "v(([0-9]|[1-9][0-9]+)\\.([0-9]|[1-9][0-9]+)\\.([0-9]|[1-9][0-9]+))" last-tag)))
   (cond
    ((string=? last-tag "none") #f)
    ((not version-matched) (lypm:err "LYPM cannot understand version of the last git tag: " version-matched))
    (else (match:substring version-matched 1))))
)


#(define (lypm:publish)

  (define (cmd:snake->hyphens arg)
   "Example: MY_ARG -> my-arg"
   (regexp-substitute/global #f "_"
    (string-downcase arg) 'pre "-" 'post))

  (define (cmd:resolve-vars cmd)
   "Resolve header args to values within a command
    Example: echo v\"$LYPM_VERSION\" -> echo v1.1.1"
   (regexp-substitute/global #f
    "\"\\$([A-Z_]+)\"" cmd 'pre
    (lambda (m)
     (let* ((arg (match:substring m 1))
            (key (string->symbol (cmd:snake->hyphens arg)))
            (prop (lypm:header key)))
      (if prop prop arg))) 'post))


  (define (CMD:assert cmd msg)
   (unless (= 0 (system cmd))
    (lypm:err msg)))

  (define (CMD:empty cmd msg-on-false msg-on-fail)
   ;; TO DO: msg-on-fail
   (let ((output (lypm:system cmd)))
    (unless (string=? "" output)
     (lypm:err msg-on-false "\n" output))))

  (define (CMD:not-empty cmd msg-on-false msg-on-fail)
   (let ((output (lypm:system cmd)))
    (when (string=? "" output)
     (lypm:err msg-on-false "\n" output))))

  (define (CMD:warn msg)
   (lypm:msg "WARNING\n" msg))

  ;; All commands available
  ;; for better error handling
  ;; inside LYPM.
  (define CMD `(
   (assert? . ,CMD:assert)
   (empty? . ,CMD:empty)
   (not-empty? . ,CMD:not-empty)
   (warn! . ,CMD:warn)
  ))

  (define (cmd:get cmd)
   (let ((proc (assq-ref CMD cmd)))
    (unless proc (lypm:err "Wrong command: " cmd))
    proc))

  (define (cmd:run cmd-alist)
   (let ((name (car cmd-alist))
         (args (cdr cmd-alist)))
    (apply (cmd:get name) (cons (cmd:resolve-vars (car args)) (cdr args)))))

  (for-each
   (lambda (script)
    (if (list? script)
     (cmd:run script)
     (CMD:assert (cmd:resolve-vars script) (string-append "Error while executing script: " script))))
   (eval-string
    (string-append "'("
     (call-with-input-file "publish-lypm.scm" get-string-all) ")")))

)


#(define (lypm:update)

  ;; If no publish-lypm.scm, make it.
  (unless (file-exists? "publish-lypm.scm")
   (lypm:makefile "publish-lypm.template.scm" "publish-lypm.scm"))

  ;; Compare version numbers.
  ;; If everything is correct – publish.
  (when (lypm:is-new-version?
         (lypm:last-versioned)
         (lypm:header 'lypm-version))
   (lypm:msg "Publishing...")
   (lypm:publish)
  )

)

%% TO DO: deprecate usage of this script during including.
%% Create "\publish", "\dist" etc. that should be included at the end of the script.

#(unless (file-exists? "package-lypm.ily")
  (lypm:msg "Initializing early module project...")
  (lypm:makefile "package.template.ily" "package-lypm.ily"))

%% We include what we need
%% RELATIVELY to the directory
%% this script is called from!
#(ly:set-option 'relative-includes #f)
\include "package-lypm.ily"
#(lypm:update)
\include "package-lypm.ily" %% Re-attach updated project metadata for the rest of your project's run.
#(ly:set-option 'relative-includes #t)
