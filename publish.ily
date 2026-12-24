\version "2.24.4"


#(use-modules (srfi srfi-19) ;; time
              (ice-9 pretty-print)
              (ice-9 popen)
              (ice-9 textual-ports)
              (ice-9 regex))


#(define (lypm:template name)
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


#(define (lypm:system cmd)
  "Perform a command and capture output."
  (let* ((port (open-input-pipe cmd))
         (str (get-string-all port)))
   (close-pipe port)
   str))


%% TO DO: this code should be extracted to some "utils".
#(define* (lypm-utils:format emoji #:rest strings)

  (define emoji "🌱")

  (define width (or (string->number (string-delete #\newline (lypm:system "tput cols"))) 80)) ;; Currently supporting only UNIX.

  (define* (line width str-start char-continue str-stop)
   (define offset
    (min (max 0 (1- width))
         (+ (string-length (string-delete #\newline str-start))
            (string-length (string-delete #\newline str-stop)))))
   (string-unfold
    (lambda (str) (= (string-length str) (- width offset 1)))
    (lambda (str) char-continue)
    (lambda (str) (string-append str (list->string (list char-continue))))
    "" str-start
    (lambda (n) str-stop)))

  (string-append
   (line width (string-append "\n╱" emoji " ") #\─ " * ╲\n")
   (string-concatenate strings)
   (line width (string-append "\n╲" emoji " ") #\─ " * ╱\n")))


#(define* (lypm:msg #:rest strings)
  (ly:message (apply lypm-utils:format (cons "🌱" strings))))


#(define* (lypm:err #:rest strings)
  (ly:error (apply lypm-utils:format (cons "🥀" strings))))


#(define (lypm:rmfile path)
  (when (file-exists? path)
   (delete-file path)))

#(lypm:msg "Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor incididunt ut labore et dolore magna aliqua. Ut enim ad minim veniam, quis nostrud exercitation ullamco laboris nisi ut aliquip ex ea commodo consequat. Duis aute irure dolor in reprehenderit in voluptate velit esse cillum dolore eu fugiat nulla pariatur. Excepteur sint occaecat cupidatat non proident, sunt in culpa qui officia deserunt mollit anim id est laborum.")

#(define (lypm:makefile templatename path)
  "Generate a file at 'path' from a named template."
  (let ((temp (lypm:template templatename))
        (module-port (open-file path "a")))
   (display temp module-port)
   (close module-port)))


#(define (lypm:git-config config)
  "Find git config info by name. Somewhat gimmicky.
   PROBLEM: stderr is not caught by port inside lypm:system."
  (let ((str (lypm:system (string-append "git config --get " config))))
   (regexp-substitute/global #f "\n"
    (string-append "\"" str "\"") 'pre "" 'post)))


#(define (lypm:is-new-version?)
  "Returns:
   - #f if the version is the same.
   - #t if version incremented correctly
   Throws when version incremented incorrectly
   (e.g. diminished or did not reset patch number)."

  (define (version->list str)
   (map string->number (string-split str #\.)))

  (let ((v-old (lypm:last-versioned))
        (v-new (lypm:header 'lypm-version)))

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
        (else #t)))))))
)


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
         (version-matched (string-match "v([0-9]+\\.[0-9]+\\.[0-9]+)" last-tag)))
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
  (when (lypm:is-new-version?)
   (lypm:msg "Publishing...")
   (lypm:publish)
  )

)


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
