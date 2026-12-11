\version "{{(lilypond-version)}}"

#(define-public early:modules
  (if (defined? 'early:modules)
   early:modules '()))

#(define (early-modules:register name package)
  (when (assoc-ref early:modules name)
   (ly:error (string-append "🥀 Module named \"" name "\" is already registered.")))
  (set! early:modules
   (assq-set! early:modules name package)))

\include "package.epm.ily"

#(early-modules:register (assq-ref early:MODULE 'name) early:MODULE)
