# OCaml 编译器项目计划

## 1. 项目目标

目标是从 0 开始搭建一个小型编译器，重点在于理解编译器完整流程，而不是一开始就做一个完整工业级语言。

当前建议：

- 使用 OCaml 实现编译器
- 源语言选择简化版 MiniC 或自定义小语言
- 先实现前端：Lexer、Parser、类型检查
- 再实现中间表示 IR
- 最后实现代码生成或解释执行
- 使用现成工具：`dune`、`ocamllex`、`menhir`
- 不重新实现 `ocamllex` 或 `menhir`

第一版语言特性建议只支持：

- 整型 `int`
- 布尔型 `bool`
- 变量声明
- 赋值
- 算术表达式
- 比较表达式
- `if`
- `while`
- 函数调用
- `return`

暂不支持：

- 指针
- 数组
- 结构体
- 闭包
- 泛型
- 垃圾回收
- 复杂模块系统

---

## 2. 编译器总体架构

编译流程如下：

```text
源代码
  ↓
Lexer
  ↓
Token 流
  ↓
Parser
  ↓
AST
  ↓
Semantic Analyzer / Type Checker
  ↓
Typed AST
  ↓
IR Lowering
  ↓
IR
  ↓
Optimizer
  ↓
Optimized IR
  ↓
Codegen / Interpreter
  ↓
汇编 / LLVM IR / 解释执行结果
```

当前阶段重点：

```text
源代码 → Lexer → Token 流 → Parser → AST
```

---

## 3. 项目目录结构

当前项目结构：

```text
.
├── bin
│   ├── dune
│   └── main.ml
├── dune-project
├── lib
│   ├── dune
│   └── tokens.ml
├── mycc.opam
└── test
    ├── dune
    └── test_mycc.ml
```

推荐职责划分：

```text
bin/    可执行入口
lib/    编译器核心库
test/   测试代码
```

后续推荐结构：

```text
.
├── bin
│   ├── dune
│   └── main.ml
├── lib
│   ├── dune
│   ├── tokens.ml
│   ├── lexer.mll
│   ├── ast.ml
│   ├── parser.mly
│   └── typeck.ml
└── test
    ├── dune
    └── test_lexer.ml
```

---

## 4. dune 配置计划

### 4.1 `lib/dune`

当前最小配置：

```scheme
(library
 (name mycc_lib))
```

加入 lexer 后：

```scheme
(library
 (name mycc_lib))

(ocamllex lexer)
```

以后加入 menhir 后：

```scheme
(library
 (name mycc_lib))

(ocamllex lexer)

(menhir
 (modules parser))
```

### 4.2 `bin/dune`

```scheme
(executable
 (name main)
 (public_name mycc)
 (libraries mycc_lib))
```

### 4.3 `test/dune`

如果不使用 alcotest：

```scheme
(tests
 (names test_mycc)
 (libraries mycc_lib))
```

如果后续使用 alcotest：

```scheme
(tests
 (names test_lexer)
 (libraries mycc_lib alcotest))
```

---

## 5. Token 设计计划

Token 是 Lexer 和 Parser 之间的接口。

Token 分类的目的：

1. 区分关键字、标识符、字面量、运算符、标点符号
2. 让 Parser 能根据 Token 类型构造 AST
3. 让后续类型检查、IR 生成更容易
4. 让错误信息更清晰
5. 把无限源码字符串转换为有限符号集合

当前建议 Token 类型：

```ocaml
type t =
  | IntLit of int
  | BoolLit of bool
  | Ident of string

  | KwInt
  | KwBool
  | KwIf
  | KwElse
  | KwWhile
  | KwReturn

  | Plus
  | Minus
  | Star
  | Slash

  | EqEq
  | Neq
  | Lt
  | Gt
  | Le
  | Ge
  | Assign

  | LParen
  | RParen
  | LBrace
  | RBrace
  | Semicolon
  | Comma

  | Eof
```

建议为 Token 提供打印函数：

```ocaml
let to_string = function
  | IntLit n -> Printf.sprintf "IntLit %d" n
  | BoolLit b -> Printf.sprintf "BoolLit %b" b
  | Ident s -> Printf.sprintf "Ident %s" s
  | KwInt -> "KwInt"
  | KwBool -> "KwBool"
  | KwIf -> "KwIf"
  | KwElse -> "KwElse"
  | KwWhile -> "KwWhile"
  | KwReturn -> "KwReturn"
  | Plus -> "Plus"
  | Minus -> "Minus"
  | Star -> "Star"
  | Slash -> "Slash"
  | EqEq -> "EqEq"
  | Neq -> "Neq"
  | Lt -> "Lt"
  | Gt -> "Gt"
  | Le -> "Le"
  | Ge -> "Ge"
  | Assign -> "Assign"
  | LParen -> "LParen"
  | RParen -> "RParen"
  | LBrace -> "LBrace"
  | RBrace -> "RBrace"
  | Semicolon -> "Semicolon"
  | Comma -> "Comma"
  | Eof -> "Eof"
```

如果后面使用 Alcotest，可以补充：

```ocaml
let pp fmt t =
  Format.pp_print_string fmt (to_string t)
```

---

## 6. Token 设计原则

### 6.1 Token 按语法角色分类

常见分类：

```text
关键字 Token
标识符 Token
字面量 Token
运算符 Token
标点符号 Token
EOF Token
```

### 6.2 关键字应单独成为 Token

例如：

```text
if      => KwIf
while   => KwWhile
int     => KwInt
```

不要把关键字当成普通 `Ident`。

### 6.3 标识符需要携带字符串内容

```ocaml
Ident of string
```

因为后续符号表需要知道变量名或函数名。

### 6.4 字面量需要携带实际值

```ocaml
IntLit of int
BoolLit of bool
```

这样后续 IR 和代码生成更方便。

### 6.5 不同运算符应分开

例如：

```text
=       => Assign
==      => EqEq
<       => Lt
<=      => Le
```

不要混成一个模糊的 `Eq` 或 `Operator`。

### 6.6 Lexer 不做语义分析

Lexer 只负责识别：

```text
Ident "x"
```

不负责判断：

```text
x 是变量还是函数？
x 是否已定义？
x 的类型是什么？
```

这些留给后续语义分析。

---

## 7. Lexer 开发计划

使用 `ocamllex` 生成 lexer。

文件：

```text
lib/lexer.mll
```

由 dune 自动生成：

```text
lexer.ml
```

Lexer 的职责：

```text
读取字符流
  ↓
跳过空白和注释
  ↓
识别关键字、标识符、数字、运算符、标点
  ↓
返回 Token
```

---

## 8. 最小 lexer.mll 示例

```ocaml
{
  open Tokens
}

let white = [' ' '\t' '\r' '\n']+
let digit = ['0'-'9']
let alpha = ['a'-'z' 'A'-'Z' '_']
let ident = alpha (alpha | digit)*

rule token = parse
| white { token lexbuf }
| digit+ as n {
    match int_of_string_opt n with
    | Some v -> IntLit v
    | None -> failwith "integer literal too large"
  }
| "true" { BoolLit true }
| "false" { BoolLit false }
| "int" { KwInt }
| "bool" { KwBool }
| "if" { KwIf }
| "else" { KwElse }
| "while" { KwWhile }
| "return" { KwReturn }
| ident as s { Ident s }
| '+' { Plus }
| '-' { Minus }
| '*' { Star }
| '/' { Slash }
| "==" { EqEq }
| "!=" { Neq }
| "<=" { Le }
| ">=" { Ge }
| '<' { Lt }
| '>' { Gt }
| '=' { Assign }
| '(' { LParen }
| ')' { RParen }
| '{' { LBrace }
| '}' { RBrace }
| ';' { Semicolon }
| ',' { Comma }
| eof { Eof }
| _ as c {
    failwith (Printf.sprintf "unexpected character: %C" c)
  }
```

---

## 9. ocamllex 学习路线

不要一开始通读全部文档，建议按下面顺序学习。

### 第一步：最小闭环

目标：

```text
输入：123 x +
输出：IntLit 123, Ident x, Plus, Eof
```

掌握：

- `rule token = parse`
- `digit+`
- `ident`
- `eof`
- `Lexing.lexeme`

### 第二步：跳过空白

目标：

```text
输入：  123   x +
输出：IntLit 123, Ident x, Plus
```

掌握：

```ocaml
| white { token lexbuf }
```

### 第三步：支持关键字

目标：

```text
int if else while return
```

掌握：

- 关键字规则放在标识符规则前面
- 最长匹配原则

### 第四步：支持多字符运算符

目标：

```text
== != <= >=
```

掌握：

- `=` 和 `==`
- `<` 和 `<=`
- 最长匹配

### 第五步：支持注释

目标：

```text
// line comment
/* block comment */
```

掌握：

- 多状态 rule
- `line_comment`
- `block_comment`

### 第六步：支持位置信息

目标：

```text
报错时显示行号和列号
```

掌握：

- `Lexing.new_line`
- `lexbuf.lex_curr_p`
- 错误异常设计

---

## 10. Lexer 测试计划

测试目标：

```text
给定源码字符串
  ↓
调用 Lexer
  ↓
得到 Token 列表
  ↓
比较是否等于预期 Token 列表
```

测试文件建议：

```text
test/test_lexer.ml
```

或暂时使用：

```text
test/test_mycc.ml
```

---

## 11. 简单测试版本

```ocaml
open Mycc_lib

let lex_string s =
  let lexbuf = Lexing.from_string s in
  let rec loop acc =
    match Lexer.token lexbuf with
    | Tokens.Eof -> List.rev acc
    | tok -> loop (tok :: acc)
  in
  loop []

let string_of_tokens toks =
  String.concat "; " (List.map Tokens.to_string toks)

let check name input expected =
  let got = lex_string input in
  if got <> expected then begin
    Printf.eprintf
      "\nTest failed: %s\ninput:    %S\nexpected: %s\ngot:      %s\n"
      name
      input
      (string_of_tokens expected)
      (string_of_tokens got);
    exit 1
  end

let () =
  check "empty"
    ""
    [];

  check "integer"
    "123"
    [Tokens.IntLit 123];

  check "identifier"
    "x"
    [Tokens.Ident "x"];

  check "keyword if"
    "if"
    [Tokens.KwIf];

  check "identifier iff"
    "iff"
    [Tokens.Ident "iff"];

  check "assign"
    "="
    [Tokens.Assign];

  check "equal equal"
    "=="
    [Tokens.EqEq];

  check "simple expression"
    "x = 10 + 1"
    [
      Tokens.Ident "x";
      Tokens.Assign;
      Tokens.IntLit 10;
      Tokens.Plus;
      Tokens.IntLit 1;
    ];

  Printf.printf "All lexer tests passed\n"
```

运行：

```bash
dune test
```

---

## 12. 推荐 Lexer 测试用例

### 12.1 基础 Token

```text
""          => []
"123"       => [IntLit 123]
"x"         => [Ident "x"]
"+"         => [Plus]
```

### 12.2 空白

```text
"  123   x  " => [IntLit 123; Ident "x"]
```

### 12.3 关键字与标识符

```text
"if"        => [KwIf]
"iff"       => [Ident "iff"]
"ifx"       => [Ident "ifx"]
"int"       => [KwInt]
"integer"   => [Ident "integer"]
```

### 12.4 运算符

```text
"="         => [Assign]
"=="        => [EqEq]
"<="        => [Le]
"<"         => [Lt]
```

### 12.5 完整语句

```text
int x = 10;
```

期望：

```text
KwInt
Ident "x"
Assign
IntLit 10
Semicolon
```

---

## 13. Parser 阶段计划

Lexer 稳定后，进入 Parser 阶段。

Parser 使用 `menhir`。

文件：

```text
lib/parser.mly
```

职责：

```text
Token 流
  ↓
Parser
  ↓
AST
```

需要先定义 AST：

```text
lib/ast.ml
```

AST 示例：

```ocaml
type expr =
  | IntLit of int
  | BoolLit of bool
  | Var of string
  | BinOp of binop * expr * expr

and binop =
  | Add
  | Sub
  | Mul
  | Div
  | Lt
  | Gt
  | Le
  | Ge
  | Eq
  | Neq
```

Parser 阶段目标：

1. 解析表达式
2. 解析变量声明
3. 解析赋值语句
4. 解析 `if`
5. 解析 `while`
6. 解析函数定义
7. 输出 AST

---

## 14. 类型检查阶段计划

Parser 完成后，进入类型检查。

目标：

1. 建立符号表
2. 检查变量是否定义
3. 检查变量是否重复定义
4. 检查表达式类型
5. 检查函数参数类型和数量
6. 检查 `return` 类型

推荐文件：

```text
lib/symbol.ml
lib/env.ml
lib/typeck.ml
```

---

## 15. IR 阶段计划

类型检查完成后，把 Typed AST  lowering 到 IR。

第一版建议使用简单三地址码：

```text
t0 = 10
t1 = x + t0
return t1
```

暂不要求 SSA。

推荐文件：

```text
lib/ir.ml
lib/ir_lowering.ml
lib/ir_passes.ml
```

IR 阶段目标：

1. 定义 IR 数据结构
2. 从 Typed AST 生成 IR
3. 打印 IR
4. 实现 IR 解释器
5. 后续再加优化

---

## 16. 后端阶段计划

后端有三条路线。

### 路线 A：生成 x86-64 汇编

适合第一次写编译器。

优点：

- 更容易理解编译流程
- 不依赖 LLVM
- 可直接用系统编译器链接

### 路线 B：生成 RISC-V 汇编

适合教学或操作系统课程。

优点：

- 指令规整
- 可用 QEMU 测试

### 路线 C：生成 LLVM IR

适合想快速获得优化能力。

优点：

- 可利用 LLVM 后端
- 更容易做多平台
- 更容易获得优化 pass

当前建议：

> 第一版先生成汇编或先做 IR 解释器，后续再考虑 LLVM。

---

## 17. 开发里程碑

### M1：完成 Token 定义

产出：

```text
lib/tokens.ml
```

标准：

- Token 类型清晰
- 能打印 Token
- 能支持最小语言

---

### M2：完成 Lexer

产出：

```text
lib/lexer.mll
```

标准：

- 能识别数字
- 能识别标识符
- 能识别关键字
- 能识别运算符
- 能跳过空白
- 能报告非法字符

---

### M3：完成 Lexer 测试

产出：

```text
test/test_lexer.ml
```

标准：

- `dune test` 通过
- 基础 Token 测试通过
- 关键字测试通过
- 多字符运算符测试通过

---

### M4：完成 Parser

产出：

```text
lib/ast.ml
lib/parser.mly
```

标准：

- 能把 Token 流转成 AST
- 能解析表达式
- 能解析语句
- 能解析函数

---

### M5：完成类型检查

产出：

```text
lib/typeck.ml
```

标准：

- 能检查未定义变量
- 能检查重复定义
- 能检查类型错误
- 能检查函数调用错误

---

### M6：完成 IR 和解释器

产出：

```text
lib/ir.ml
lib/ir_lowering.ml
lib/ir_interp.ml
```

标准：

- 能输出 IR
- 能解释执行 IR
- 能运行简单程序

---

### M7：完成代码生成

产出：

```text
lib/backend/...
```

标准：

- 能生成汇编或 LLVM IR
- 能编译简单程序
- 能运行并得到正确退出码

---

## 18. 当前阶段任务

当前最重要的是完成 Lexer。

具体任务：

1. 完善 `lib/tokens.ml`
2. 创建 `lib/lexer.mll`
3. 在 `lib/dune` 中加入：

```scheme
(ocamllex lexer)
```

4. 在 `bin/main.ml` 中打印 Token
5. 在 `test/test_mycc.ml` 或 `test/test_lexer.ml` 中测试 Lexer
6. 运行：

```bash
dune build
dune test
```

---

## 19. 当前推荐命令

构建：

```bash
dune build
```

测试：

```bash
dune test
```

运行 lexer 打印工具：

```bash
dune exec bin/main.exe
```

格式化：

```bash
dune fmt
```

清理：

```bash
rm -rf _build
```

---

## 20. 推荐 `.gitignore`

```gitignore
# OCaml / dune 构建产物
_build/
_dune/
*.install

# 本地 opam switch
_opam/

# OCaml 编译中间产物
*.cmi
*.cmo
*.cma
*.cmx
*.cmxa
*.o
*.a
*.so
*.byte
*.native

# Merlin / OCaml LSP / 编辑器生成文件
.merlin
.ocaml/
.vscode/
.idea/
*.swp
*.swo
*~

# 测试覆盖率产物
coverage/
*.coverage
bisect*.out
bisect*.html

# 系统文件
.DS_Store
Thumbs.db

# 如果 mycc.opam 是自动生成的，可以忽略
# mycc.opam
```

---

## 21. 核心原则

1. 先跑通完整流程，再做复杂优化
2. 先支持最小语言，再扩展特性
3. 先写测试，再修 bug
4. Lexer 只做词法分析，不做语义分析
5. Token 设计服务于 Parser
6. 不重复造轮子，可以直接使用 `ocamllex` 和 `menhir`
7. 每个阶段都要有可运行、可测试的产出

---

## 22. 下一步

下一步建议：

1. 确定最小语言语法
2. 完善 `tokens.ml`
3. 写 `lexer.mll`
4. 写 `test_lexer`
5. 运行：

```bash
dune build
dune test
```

当下面输入：

```text
int x = 10 + 20;
```

能够稳定输出：

```text
KwInt
Ident "x"
Assign
IntLit 10
Plus
IntLit 20
Semicolon
```

Lexer 阶段就可以认为基本完成。
