type token =
  | KwInt (* type int  *)
  | KwBool (* type bool *)
  | KwIf
  | KwElse
  | KwWhile
  | KwReturn
  | Ident of string (* Ident name with type string *)
  | IntLit of int
  | BoolLit of bool
  | Plus (* + *)
  | Minus (* - *)
  | Star (* * *)
  | Slash (* / *)
  | Assign (* = *)
  | Eqeq (* == *)
  | Neq (* != *)
  | Gt (* greater than *)
  | Lt (* less than *)
  | Ge (* greater equal *)
  | Le (* less equal *)
  | LParen (* ( *)
  | RParen (* ) *)
  | LBrace (* { *)
  | RBrace (* } *)
  | Semicolon (* ; *)
  | Comma (* , *)
  | Eof
