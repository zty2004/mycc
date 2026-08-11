{
    open Tokens
}

let digit = ['0'-'9']
let alpha = ['a'-'z' 'A'-'Z' '_']
let ident = alpha (alpha | digit)*
let white = [' ' '\t' '\r']

rule token = parse
    | white+ { token lexbuf }
    | '\n' { Lexing.new_line lexbuf; token lexbuf }
    | "int" { KwInt }
    | "bool" { KwBool }
    | "if" { KwIf }
    | "else" { KwElse }
    | "while" { KwWhile }
    | "return" { KwReturn }
    | "true" { BoolLit true }
    | "false" { BoolLit false }
    | digit+ as n { IntLit (int_of_string n) }
    | ident as i { Ident i }
    | "+" { Plus }
    | "-" { Minus }
    | "*" { Star }
    | "/" { Slash }
    | "=" { Assign }
    | "==" { Eqeq }
    | "!=" { Neq }
    | ">" { Gt }
    | "<" { Lt }
    | ">=" { Ge }
    | "<=" { Le }
    | "(" { LParen }
    | ")" { RParen }
    | "{" { LBrace }
    | "}" { RBrace }
    | ";" { Semicolon }
    | "," { Comma }
    | eof { Eof }
    | _ as c { failwith (Printf.sprintf "unexpected character: %c" c) }