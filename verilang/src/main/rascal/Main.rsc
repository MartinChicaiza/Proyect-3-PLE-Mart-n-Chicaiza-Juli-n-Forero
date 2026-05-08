module Main

import IO;
import Syntax;
import AST;
import Checker;
import ParseTree;
import String;
import List;
import Message;

// ============================================================
// IMPLODE: Convert Parse Tree → AST
// ============================================================

Program buildAST(start[Program] pt) {
    return buildProgram(pt.top);
}

Program buildProgram((Program) `<Module m>`) = program(buildModule(m));

Module buildModule((Module) `defmodule <Id name> <Import* imports> <Definition* defs> end`) 
    = \module("<name>", [buildImport(i) | i <- imports], [buildDefinition(d) | d <- defs]);

Import buildImport((Import) `using <Id name>`) = \import("<name>");

Definition buildDefinition((Definition) `<SpaceDef sd>`) = spaceDef(buildSpaceDef(sd));
Definition buildDefinition((Definition) `<OperatorDef od>`) = operatorDef(buildOperatorDef(od));
Definition buildDefinition((Definition) `<RuleDef rd>`) = ruleDef(buildRuleDef(rd));
Definition buildDefinition((Definition) `<VarDecl vd>`) = varDecl(buildVarDecl(vd));
Definition buildDefinition((Definition) `<ExpressionDef ed>`) = expressionDef(buildExpressionDef(ed));

SpaceDef buildSpaceDef((SpaceDef) `defspace <Id name> \< <Id parent> end`) 
    = spaceDefWithParent("<name>", "<parent>");
SpaceDef buildSpaceDef((SpaceDef) `defspace <Id name> end`) 
    = spaceDefNoParent("<name>");
SpaceDef buildSpaceDef((SpaceDef) `defspace <Id name> : <Type tp> end`)
    = spaceDefTyped("<name>", buildType(tp));
SpaceDef buildSpaceDef((SpaceDef) `defspace <Id name> : <Type tp> \< <Id parent> end`)
    = spaceDefTypedWithParent("<name>", buildType(tp), "<parent>");

OperatorDef buildOperatorDef((OperatorDef) `defoperator <Id name> : <Type tp> -\> <Type ret> <AttributeList attrs> end`)
    = operatorDefWithAttrs("<name>", buildType(tp), buildType(ret), buildAttributeList(attrs));
OperatorDef buildOperatorDef((OperatorDef) `defoperator <Id name> : <Type tp> -\> <Type ret> end`)
    = operatorDefNoAttrs("<name>", buildType(tp), buildType(ret));

RuleDef buildRuleDef((RuleDef) `defrule <OperatorApp lhs> -\> <OperatorApp rhs> end`)
    = AST::ruleDef(buildOperatorApp(lhs), buildOperatorApp(rhs));

VarDecl buildVarDecl((VarDecl) `defvar <{VarItem ","}+ vars> end`)
    = AST::varDecl([buildVarItem(v) | v <- vars]);

VarItem buildVarItem((VarItem) `<Id name> : <Type tp>`) = varItem("<name>", buildType(tp));

ExpressionDef buildExpressionDef((ExpressionDef) `defexpression <Expression expr> <AttributeList attrs> end`)
    = expressionDefWithAttrs(buildExpression(expr), buildAttributeList(attrs));
ExpressionDef buildExpressionDef((ExpressionDef) `defexpression <Expression expr> end`)
    = expressionDefNoAttrs(buildExpression(expr));

// --- Type building ---
Type buildType((Type) `integer`) = typeInt();
Type buildType((Type) `boolean`) = typeBool();
Type buildType((Type) `char`) = typeChar();
Type buildType((Type) `string`) = typeStr();
Type buildType((Type) `<Id name>`) = typeUser("<name>");
Type buildType((Type) `<Type from> -\> <Type to>`) = typeArrow(buildType(from), buildType(to));

OperatorApp buildOperatorApp((OperatorApp) `( <Id name> <Expression* args> )`)
    = operatorApp("<name>", [buildExpression(e) | e <- args]);

Expression buildExpression((Expression) `<Quantifier q> <Expression expr>`) 
    = quantExpr(buildQuantifier(q), buildExpression(expr));
Expression buildExpression((Expression) `<BinaryExpr b>`) 
    = binaryExpr(buildBinaryExpr(b));

Quantifier buildQuantifier((Quantifier) `forall <Id var> in <Id \set> .`)
    = quantifierForall("<var>", "<\set>");
Quantifier buildQuantifier((Quantifier) `exists <Id var> in <Id \set> .`)
    = quantifierExists("<var>", "<\set>");

BinaryExpr buildBinaryExpr((BinaryExpr) `<SimpleExpr first> <{BinOp SimpleExpr}* rest>`) {
    list[tuple[BinOp op, SimpleExpr expr]] restList = [];
    return binaryExpr(buildSimpleExpr(first), restList);
}

SimpleExpr buildSimpleExpr((SimpleExpr) `<OperatorApp app>`) = AST::operatorApp(buildOperatorApp(app));
SimpleExpr buildSimpleExpr((SimpleExpr) `<Id name>`) = identifier("<name>");
SimpleExpr buildSimpleExpr((SimpleExpr) `<IntLiteral n>`) = intLit(toInt("<n>"));
SimpleExpr buildSimpleExpr((SimpleExpr) `<FloatLiteral f>`) = floatLit(toReal("<f>"));
SimpleExpr buildSimpleExpr((SimpleExpr) `<BoolLiteral b>`) = boolLit("<b>" == "true");
SimpleExpr buildSimpleExpr((SimpleExpr) `<CharLiteral c>`) = charLit("<c>");
SimpleExpr buildSimpleExpr((SimpleExpr) `<StringLiteral s>`) = stringLit("<s>");
SimpleExpr buildSimpleExpr((SimpleExpr) `( <Expression expr> )`) = parenExpr(buildExpression(expr));

AttributeList buildAttributeList((AttributeList) `[ <Attribute+ attrs> ]`)
    = attributeList([buildAttribute(a) | a <- attrs]);

Attribute buildAttribute((Attribute) `<Id name>`) = attrSimple("<name>");
Attribute buildAttribute((Attribute) `<Id key> : <Id val>`) = attrKeyVal("<key>", "<val>");

// ============================================================
// INTERPRETER: Process the AST and print results
// ============================================================

void interpretProgram(Program p) {
    println("=== VeriLang Program Execution ===\n");
    interpretModule(p.\mod);
    println("\n=== End of Execution ===");
}

void interpretModule(Module m) {
    println("Module: <m.name>");
    println("---");
    
    if (size(m.imports) > 0) {
        println("\nImports:");
        for (Import imp <- m.imports) {
            println("  - <imp.name>");
        }
    }
    
    if (size(m.defs) > 0) {
        println("\nDefinitions:");
        for (Definition d <- m.defs) {
            interpretDefinition(d);
        }
    }
}

void interpretDefinition(spaceDef(SpaceDef sd)) {
    switch (sd) {
        case spaceDefWithParent(str name, str parent):
            println("  [Space] <name> extends <parent>");
        case spaceDefNoParent(str name):
            println("  [Space] <name>");
        case spaceDefTyped(str name, Type tp):
            println("  [Space] <name> : <printType(tp)>");
        case spaceDefTypedWithParent(str name, Type tp, str parent):
            println("  [Space] <name> : <printType(tp)> extends <parent>");
    }
}

void interpretDefinition(operatorDef(OperatorDef od)) {
    switch (od) {
        case operatorDefWithAttrs(str name, Type tp, Type ret, AttributeList attrs):
            println("  [Operator] <name> : <printType(tp)> -\> <printType(ret)> <printAttrs(attrs)>");
        case operatorDefNoAttrs(str name, Type tp, Type ret):
            println("  [Operator] <name> : <printType(tp)> -\> <printType(ret)>");
    }
}

void interpretDefinition(ruleDef(RuleDef rd)) {
    println("  [Rule] <printOperatorApp(rd.lhs)> -\> <printOperatorApp(rd.rhs)>");
}

void interpretDefinition(varDecl(VarDecl vd)) {
    for (VarItem vi <- vd.vars) {
        println("  [Variable] <vi.name> : <printType(vi.tp)>");
    }
}

void interpretDefinition(expressionDef(ExpressionDef ed)) {
    switch (ed) {
        case expressionDefWithAttrs(Expression expr, AttributeList attrs):
            println("  [Expression] <printExpr(expr)> <printAttrs(attrs)>");
        case expressionDefNoAttrs(Expression expr):
            println("  [Expression] <printExpr(expr)>");
    }
}

// ============================================================
// PRETTY PRINTING helpers
// ============================================================

str printType(typeInt()) = "integer";
str printType(typeBool()) = "boolean";
str printType(typeChar()) = "char";
str printType(typeStr()) = "string";
str printType(typeUser(str name)) = name;
str printType(typeArrow(Type from, Type to)) = "<printType(from)> -\> <printType(to)>";

str printOperatorApp(operatorApp(str name, list[Expression] args)) {
    if (size(args) == 0) return "(<name>)";
    return "(<name> <intercalate(" ", [printExpr(e) | e <- args])>)";
}

str printExpr(quantExpr(Quantifier q, Expression expr)) {
    switch (q) {
        case quantifierForall(str var, str \set): return "forall <var> in <\set>. <printExpr(expr)>";
        case quantifierExists(str var, str \set): return "exists <var> in <\set>. <printExpr(expr)>";
    }
    return "";
}

str printExpr(binaryExpr(BinaryExpr b)) = printBinaryExpr(b);

str printBinaryExpr(binaryExpr(SimpleExpr first, list[tuple[BinOp op, SimpleExpr expr]] rest)) {
    str result = printSimpleExpr(first);
    for (<BinOp op, SimpleExpr expr> <- rest) {
        result += " <printBinOp(op)> <printSimpleExpr(expr)>";
    }
    return result;
}

str printSimpleExpr(AST::operatorApp(OperatorApp app)) = printOperatorApp(app);
str printSimpleExpr(identifier(str name)) = name;
str printSimpleExpr(intLit(int n)) = "<n>";
str printSimpleExpr(floatLit(real f)) = "<f>";
str printSimpleExpr(boolLit(bool b)) = "<b>";
str printSimpleExpr(charLit(str c)) = c;
str printSimpleExpr(stringLit(str s)) = s;
str printSimpleExpr(parenExpr(Expression expr)) = "(<printExpr(expr)>)";

str printBinOp(\and()) = "and";
str printBinOp(\or()) = "or";
str printBinOp(\neg()) = "neg";
str printBinOp(eq()) = "=";
str printBinOp(imp()) = "=\>";
str printBinOp(arrow()) = "-\>";
str printBinOp(\in()) = "in";
str printBinOp(lt()) = "\<";
str printBinOp(gt()) = "\>";
str printBinOp(lte()) = "\<=";
str printBinOp(gte()) = "\>=";
str printBinOp(neq()) = "\<\>";
str printBinOp(add()) = "+";
str printBinOp(sub()) = "-";
str printBinOp(mul()) = "*";
str printBinOp(div()) = "/";
str printBinOp(pow()) = "**";
str printBinOp(\mod()) = "%";

str printAttrs(attributeList(list[Attribute] attrs)) {
    return "[<intercalate(", ", [printAttr(a) | a <- attrs])>]";
}

str printAttr(attrSimple(str name)) = name;
str printAttr(attrKeyVal(str key, str val)) = "<key>:<val>";

// ============================================================
// MAIN ENTRY POINT
// ============================================================

void main(loc file = |project://verilang/instance/ejemplo1_para_verificar_highlights.vl|) {
    println("Parsing file: <file>");
    
    // Step 1: Parse the .vl file
    start[Program] pt = parse(#start[Program], file);
    println("Parsing successful!\n");
    
    // Step 2: Build the AST from the parse tree
    Program ast = buildAST(pt);
    
    // Step 3: Interpret and display results
    interpretProgram(ast);
    
    // Step 4: Type checking with TypePal
    println("\n=== Type Checking ===\n");
    list[Message] msgs = checkVeriLang(pt);
    
    if (size(msgs) == 0) {
        println("No type errors found. Program is valid!");
    } else {
        println("Found <size(msgs)> issue(s):");
        for (Message msg <- msgs) {
            println("  - <msg>");
        }
    }
}
