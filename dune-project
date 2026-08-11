(lang dune 3.24)

(name mycc)

(generate_opam_files true)

(source
 (github zty2004/mycc))

(authors "zuotianyou <zuotianyou.zty@alibaba-inc.com>")

(maintainers "zuotianyou <zuotianyou.zty@alibaba-inc.com>")

(license MIT)

(package
 (name mycc)
 (synopsis "A toy C compiler written in OCaml")
 (description
  "mycc is a small compiler for a subset of C, implemented in OCaml as a hands-on exercise in compiler construction.")
 (depends ocaml)
 (tags
  ("compiler" "c" "lexer")))

; See the complete stanza docs at https://dune.readthedocs.io/en/stable/reference/dune-project/index.html
