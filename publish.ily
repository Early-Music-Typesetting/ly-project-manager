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


#(define* (lypm:msg #:rest strings)
  (display (string-concatenate (append '("\n┌🌱─\n") strings '("\n└🌱─\n")))))


#(define* (lypm:err #:rest strings)
  (ly:error (string-concatenate (append '("\n┌🥀─\n") strings '("\n└🥀─\n")))))


#(define (lypm:rmfile path)
  (when (file-exists? path)
   (delete-file path)))


#(define (lypm:makefile templatename path)
  "Generate a file at 'path' from a named template."
  (let ((temp (lypm:template templatename))
        (module-port (open-file path "a")))
   (display temp module-port)
   (close module-port)))


#(define (lypm:system cmd)
  "Perform a command and capture output."
  (let* ((port (open-input-pipe cmd))
         (str (get-string-all port)))
   (close-pipe port)
   str))


#(define (lypm:git-config config)
  "Find git config info by name. Somewhat gimmicky.
   PROBLEM: stderr is not caught by port inside lypm:system."
  (let ((str (lypm:system (string-append "git config --get " config))))
   (regexp-substitute/global #f "\n"
    (string-append "\"" str "\"") 'pre "" 'post)))


#(define (lypm:parse-lock)
  "Parse content of lock as Scheme alist."
  (eval-string
   (string-append "'" (call-with-input-file ".lypm-lock" get-string-all))))


#(define (lypm:package->lock)
  "Convert package '.ily' file to lock's scheme object."
  (let ((header-props (headers-property-alist-chain (list $defaultheader)))
        (port (open-file ".lypm-lock" "w")))
   ; TO DO 1: throw when value is a procedure or object (that results in string <...>).
   ; TO DO 2: what if there are more headers? Now I simply use "car".
   ; TO DO 3: publish-scripts do not survive pretty-printing and dissapear.
   (pretty-print
    (sort (car header-props)
     (lambda (prev next)
      (symbol<? (car prev) (car next))))
    port)
   (close port))
)


#(define (lypm:lock->package)
  "Convert lock's scheme object to a LilyPond
   syntax containing package's header."
  ; (lypm:parse-lock))
  (ly:error "Not implemented: recovering package from lock."))


#(define (lypm:is-new-version? v-old v-new)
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
    (when (null? old) (lypm:err "Early project current version was malformed (must be MAJOR.MINOR.PATCH): " v-old))
    (when (null? new) (lypm:err "Early project future version was malformed (must be MAJOR.MINOR.PATCH): " v-new))
    (let ((o (car old))
          (n (car new)))
     (cond
      ((> o n) (lypm:err "New version cannot decrement: is \"" v-old "\" but was meant to be \"" v-new "\"."))
      ((= o n) (loop (cdr old) (cdr new)))
      ((not (= o (1- n))) (lypm:err "Version must increase incrementally (\"" v-old "\" jumped to \"" v-new "\")."))
      ((not (= 0 (apply + (cdr new)))) (lypm:err "Increased version must reset all minor version numbers to 0 (\"" v-old "\" can't be followed by \"" v-new "\")."))
      (else #t)))))
)


#(define (lypm:header field)
  (ly:modules-lookup (list $defaultheader) field)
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

  (define (CMD:warn msg)
   (lypm:msg "WARNING\n" msg))

  ;; All commands available
  ;; for better error handling
  ;; inside LYPM.
  (define CMD `(
   (assert? . ,CMD:assert)
   (empty? . ,CMD:empty)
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
    (display script)
    (if (list? script)
     (cmd:run script)
     (CMD:assert (cmd:resolve-vars cmd) (string-append "Error while executing script: " cmd))))
   (eval-string
    (string-append "'("
     (call-with-input-file "publish-lypm.scm" get-string-all) ")")))

)

#(define (lypm:update)

  ;; If no .lypm-lock, make it.
  (unless (file-exists? ".lypm-lock")
   (lypm:package->lock))

  ;; If no publish-lypm.scm, make it (vanilla).
  (unless (file-exists? "publish-lypm.scm")
   (lypm:makefile "script-templates/vanilla.scm" "publish-lypm.scm"))

  ;; Compare version numbers.
  ;; If everything is correct – publish.
  (let* ((lock-curr-as-str (call-with-input-file ".lypm-lock" get-string-all))
         (lock-curr (eval-string (string-append "'" lock-curr-as-str)))
         (version-curr (assq-ref lock-curr 'header:lypm-version))
         (version-future (lypm:header 'lypm-version))
         (publishable? (lypm:is-new-version? version-curr version-future)))

   ; (lypm:compare-versions)
   (newline)(display version-curr)
   (newline)(display version-future)
   (newline)(display publishable?)(newline)

   ; (when publishable?
   ;  (lypm:package->lock)
   ;  (lypm:publish)
   ; )
   (lypm:msg "Publishing...")
   (lypm:publish)

))


% Create package-lypm.ily
% (or recreate it if project
% is already initialized).
#(unless (file-exists? "package-lypm.ily")
  (cond
   ((file-exists? ".lypm-lock")
    (lypm:msg "Recovering early module project...")
    (lypm:lock->package))
   (else
    (lypm:msg "Initializing early module project...")
    (lypm:makefile "package.template.ily" "package-lypm.ily"))))

\include "package-lypm.ily"

#(lypm:update)

\include "package-lypm.ily"
