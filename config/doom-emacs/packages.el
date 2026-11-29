;;; Copyright 2024 Google LLC
;;; SPDX-FileCopyrightText: 2023-2026 Dom 'shymega' Rodriguez <shymega@shymega.org.uk>
;;;
;;; SPDX-License-Identifier: GPL-3.0-only

;; -*- no-byte-compile: t; -*-
;;; $DOOMDIR/packages.el

(package! w3m)
(package! erc-hl-nicks)
(package! dotenv-mode)
(package! 1password
  :recipe (:host github :repo "kamushadenes/1password.el" :files ("*.el"))
  :pin "d493405ef663654a497f9586788dfff7de26e9de")
(package! darkman
   :recipe (:host nil :repo "https://git.sr.ht/~grtcdr/darkman.el" :files ("*.el"))
   :pin "136eac628595c6777eb6b2246a014dfcb3b6c625")
(package! direnv)
(package! ement)
(package! vdirel
  :recipe (:host github :repo "DamienCassou/vdirel" :files ("*.el"))
  :pin "d60439f0b2b55f2e220241fe73f7f79af80aaad8")
(package! org-re-reveal)
