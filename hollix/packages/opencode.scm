(define-module (hollix packages opencode)
  #:use-module (guix build-system trivial)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (gnu packages base)
  #:use-module (gnu packages bash)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages elf)
  #:export (opencode))

;; OpenCode publishes a Bun single-file executable with an embedded payload.
;; Change only its ELF interpreter; changing its dynamic section can corrupt
;; the payload.  The launcher supplies Guix's glibc library directory.
(define-public opencode
  (package
    (name "opencode")
    (version "2.5.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/anomalyco/opencode/releases/download/v"
             version "/opencode-linux-x64.tar.gz"))
       (sha256
        (base32 "1vqx55j7p1kgp29d7bxgd57h8lk907ybbxd18bm9h731vsrrzys4"))))
    (build-system trivial-build-system)
    (arguments
     (list
      #:modules '((guix build utils))
      #:builder
      #~(begin
          (use-modules (guix build utils))
          (let* ((out #$output)
                 (stage (string-append (getcwd) "/stage"))
                 (payload (string-append out "/libexec/opencode/opencode"))
                 (bin (string-append out "/bin"))
                 (gzip (search-input-file %build-inputs "/bin/gzip"))
                 (tar (search-input-file %build-inputs "/bin/tar"))
                 (bash (search-input-file %build-inputs "/bin/bash"))
                 (patchelf (search-input-file %build-inputs "/bin/patchelf"))
                 (loader (search-input-file
                          %build-inputs "/lib/ld-linux-x86-64.so.2"))
                 (libc (dirname (search-input-file
                                 %build-inputs "/lib/libc.so.6"))))
            (mkdir-p stage)
            (invoke tar "--use-compress-program" gzip "-xf"
                    #$source "-C" stage)
            (mkdir-p (dirname payload))
            (copy-file (string-append stage "/opencode") payload)
            (chmod payload #o755)
            (invoke patchelf "--set-interpreter" loader payload)
            (mkdir-p bin)
            (call-with-output-file (string-append bin "/opencode")
              (lambda (port)
                (format port
                        "#!~a\nexport LD_LIBRARY_PATH=~a${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}\nexec ~a \"$@\"\n"
                        bash libc payload)))
            (chmod (string-append bin "/opencode") #o755)))))
    (inputs (list bash-minimal glibc gzip patchelf tar))
    (supported-systems '("x86_64-linux"))
    (home-page "https://github.com/anomalyco/opencode")
    (synopsis "Open-source AI coding agent for the terminal")
    (description
     "OpenCode is an AI-powered coding agent.  This package installs the
upstream Linux x86-64 release binary and adapts its ELF interpreter and
runtime library path for Guix.")
    (license license:expat)))
