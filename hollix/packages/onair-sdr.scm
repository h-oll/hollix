(define-module (hollix packages onair-sdr)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system cmake)
  #:use-module (guix download)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (gnu packages audio)
  #:use-module (gnu packages cmake)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages python)
  #:use-module (gnu packages radio)
  #:use-module (gnu packages rust)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages video)
  #:use-module (gnu packages libusb)
  #:use-module (gnu packages gl)
  #:export (onair-sdr))

(define-public onair-sdr
  (package
    (name "onair-sdr")
    (version "5.1")
    (source
     (origin
       (method url-fetch)
       (uri (string-append
             "https://github.com/adswill/OnAir-SDR/archive/refs/tags/v"
             version ".tar.gz"))
       (sha256
        (base32 "11gd9n32ashpmdsf0dkqmqm8758r7gcczllfny86cr9hmf72ani0"))))
    (build-system cmake-build-system)
    (arguments
     (list
      ;; The upstream test option also enables a large set of developer tools;
      ;; keep this first package focused on the desktop application.
      #:tests? #f
      ;; The upstream default target also compiles many stand-alone test
      ;; executables even when DECT2_BUILD_TESTS is disabled. Build the GUI
      ;; target and its declared runtime helpers only.
      ;; Guix appends its default load-average limit (the host's CPU count).
      ;; The desktop is also used for other builds, so allow this eight-job
      ;; build to keep its workers busy when the host load is slightly above
      ;; that limit.
      #:make-flags #~(list "-l" "100" "dect2")
      #:configure-flags
      #~(list "-DCMAKE_BUILD_TYPE=Release"
              "-DDECT2_BUILD_APP=ON"
              "-DDECT2_BUILD_TESTS=OFF"
              "-DDECT2_CCACHE=OFF"
              "-DDECT2_HAVE_HAMLIB=ON"
              ;; moonshine_models.cpp references the runtime loader symbols
              ;; even when the optional backend is disabled upstream.
              ;; Enabling this adapter only adds dlopen-based runtime support;
              ;; it does not fetch or bundle Moonshine libraries or models.
              "-DDECT2_WITH_MOONSHINE=ON"
              "-DDECT2_WITH_RFNM=OFF"
              "-DDECT2_WITH_SOAPY=ON"
              "-DDECT2_WITH_WHISPER=OFF"
              ;; Upstream downloads a prebuilt AccessKit archive at configure
              ;; time; keep this derivation offline and reproducible.
              "-DONAIR_ACCESSKIT=OFF"
              "-DONAIR_VERSION=5.1")
      #:phases
      #~(modify-phases %standard-phases
          (add-after 'unpack 'make-modprobe-configs-store-safe
            (lambda _
              ;; Guix builds cannot write directly into /etc. Keep upstream's
              ;; optional blacklist files available under the package share
              ;; directory for users who choose to install them system-wide.
              (substitute* "CMakeLists.txt"
                (("DESTINATION /etc/modprobe.d")
                 "DESTINATION share/onair/modprobe.d"))))
          (add-after 'unpack 'disable-default-update-check
            (lambda _
              ;; Guix owns application updates. Do not have a fresh profile
              ;; poll upstream; retain the UI option for users who opt in.
              (substitute* "app/app.h"
                (("bool updCheck = true, updAuto = false")
                 "bool updCheck = false, updAuto = false"))
              (substitute* "app/state/prefs.cpp"
                (("flagB\\(\"updCheck\", AT\\(a\\.updCheck\\), true\\)")
                 "flagB(\"updCheck\", AT(a.updCheck), false)")))))))
    (native-inputs
     (list cmake pkg-config python rust (list rust "cargo")))
    (inputs
     (list ffmpeg
           glfw
           hackrf
           hamlib
           libusb
           openssl
           soapysdr))
    (home-page "https://github.com/adswill/OnAir-SDR")
    (synopsis "Software-defined radio receiver")
    (description
     "OnAir SDR is a software-defined radio receiver with a graphical
interface, support for many digital and analogue modes, and interfaces for
SDR hardware. This package builds its Linux desktop application from source
with Guix-provided FFmpeg, radio libraries, and build tools.")
    (license license:gpl3+)))
