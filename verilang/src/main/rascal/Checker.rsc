module Checker

import Syntax;

// Extend TypePal (not import!) so that our collect functions are visible to TypePal
extend analysis::typepal::TypePal;

import ParseTree;
import String;
import List;
import Set;
import IO;

// ============================================================
// CUSTOM TYPES for VeriLang in TypePal
// ============================================================

data AType
    = intType()
    | boolType()
    | charType()
    | strType()
    | userType(str name)
    | arrowType(AType from, AType to)
    | spaceType(str name)
    | operatorAType(str name, AType from, AType to)
    | moduleType(str name)
    ;

// Pretty-print AType for error messages
str prettyAType(intType()) = "integer";
str prettyAType(boolType()) = "boolean";
str prettyAType(charType()) = "char";
str prettyAType(strType()) = "string";
str prettyAType(userType(str name)) = name;
str prettyAType(arrowType(AType from, AType to)) = "<prettyAType(from)> -\> <prettyAType(to)>";
str prettyAType(spaceType(str name)) = "space(<name>)";
str prettyAType(operatorAType(str name, AType from, AType to)) = "operator(<name>: <prettyAType(from)> -\> <prettyAType(to)>)";
str prettyAType(moduleType(str name)) = "module(<name>)";

// ============================================================
// Helper: Convert syntax Type to AType
// ============================================================

AType convertType((Type) `integer`) = intType();
AType convertType((Type) `boolean`) = boolType();
AType convertType((Type) `char`) = charType();
AType convertType((Type) `string`) = strType();
AType convertType((Type) `<Id name>`) = userType("<name>");
AType convertType((Type) `<Type from> -\> <Type to>`) = arrowType(convertType(from), convertType(to));

// ============================================================
// COLLECT functions for each syntax node
// ============================================================

// --- Module: creates a scope and defines the module name ---
void collect(current:(Module) `defmodule <Id name> <Import* imports> <Definition* defs> end`, Collector c) {
    c.define("<name>", variableId(), name, defType(moduleType("<name>")));
    c.enterScope(current);
    
    for (Import imp <- imports) {
        collect(imp, c);
    }
    for (Definition d <- defs) {
        collect(d, c);
    }
    
    c.leaveScope(current);
}

// --- Import ---
void collect(current:(Import) `using <Id name>`, Collector c) {
    c.use(name, {variableId()});
}

// --- SpaceDef ---
void collect(current:(SpaceDef) `defspace <Id name> end`, Collector c) {
    c.define("<name>", variableId(), name, defType(spaceType("<name>")));
}

void collect(current:(SpaceDef) `defspace <Id name> \< <Id parent> end`, Collector c) {
    c.define("<name>", variableId(), name, defType(spaceType("<name>")));
    c.use(parent, {variableId()});
}

void collect(current:(SpaceDef) `defspace <Id name> : <Type tp> end`, Collector c) {
    c.define("<name>", variableId(), name, defType(spaceType("<name>")));
    collectType(tp, c);
}

void collect(current:(SpaceDef) `defspace <Id name> : <Type tp> \< <Id parent> end`, Collector c) {
    c.define("<name>", variableId(), name, defType(spaceType("<name>")));
    collectType(tp, c);
    c.use(parent, {variableId()});
}

// --- OperatorDef ---
void collect(current:(OperatorDef) `defoperator <Id name> : <Type tp> -\> <Type ret> end`, Collector c) {
    AType fromType = convertType(tp);
    AType toType = convertType(ret);
    c.define("<name>", variableId(), name, defType(operatorAType("<name>", fromType, toType)));
    collectType(tp, c);
    collectType(ret, c);
}

void collect(current:(OperatorDef) `defoperator <Id name> : <Type tp> -\> <Type ret> <AttributeList attrs> end`, Collector c) {
    AType fromType = convertType(tp);
    AType toType = convertType(ret);
    c.define("<name>", variableId(), name, defType(operatorAType("<name>", fromType, toType)));
    collectType(tp, c);
    collectType(ret, c);
}

// --- RuleDef ---
void collect(current:(RuleDef) `defrule <OperatorApp lhs> -\> <OperatorApp rhs> end`, Collector c) {
    collect(lhs, c);
    collect(rhs, c);
}

// --- VarDecl ---
void collect(current:(VarDecl) `defvar <{VarItem ","}+ vars> end`, Collector c) {
    for (v <- vars) {
        collect(v, c);
    }
}

// --- VarItem ---
void collect(current:(VarItem) `<Id name> : <Type tp>`, Collector c) {
    AType t = convertType(tp);
    c.define("<name>", variableId(), name, defType(t));
    collectType(tp, c);
}

// --- ExpressionDef ---
void collect(current:(ExpressionDef) `defexpression <Expression expr> end`, Collector c) {
    collect(expr, c);
}

void collect(current:(ExpressionDef) `defexpression <Expression expr> <AttributeList attrs> end`, Collector c) {
    collect(expr, c);
}

// --- Expression ---
void collect(current:(Expression) `<Quantifier q> <Expression expr>`, Collector c) {
    collect(q, c);
    collect(expr, c);
}

void collect(current:(Expression) `<BinaryExpr b>`, Collector c) {
    collect(b, c);
}

// --- BinaryExpr ---
void collect(current:(BinaryExpr) `<SimpleExpr first> <{BinOp SimpleExpr}* rest>`, Collector c) {
    collect(first, c);
    for (SimpleExpr se <- rest) {
        collect(se, c);
    }
}

// --- SimpleExpr ---
void collect(current:(SimpleExpr) `<OperatorApp app>`, Collector c) {
    collect(app, c);
}

void collect(current:(SimpleExpr) `<Id name>`, Collector c) {
    c.use(name, {variableId()});
}

void collect(current:(SimpleExpr) `<IntLiteral _>`, Collector c) { }
void collect(current:(SimpleExpr) `<FloatLiteral _>`, Collector c) { }
void collect(current:(SimpleExpr) `<BoolLiteral _>`, Collector c) { }
void collect(current:(SimpleExpr) `<CharLiteral _>`, Collector c) { }
void collect(current:(SimpleExpr) `<StringLiteral _>`, Collector c) { }

void collect(current:(SimpleExpr) `( <Expression expr> )`, Collector c) {
    collect(expr, c);
}

// --- OperatorApp ---
void collect(current:(OperatorApp) `( <Id name> <Expression* args> )`, Collector c) {
    c.use(name, {variableId()});
    for (Expression arg <- args) {
        collect(arg, c);
    }
}

// --- Quantifier ---
void collect(current:(Quantifier) `forall <Id var> in <Id \set> .`, Collector c) {
    c.use(\set, {variableId()});
}

void collect(current:(Quantifier) `exists <Id var> in <Id \set> .`, Collector c) {
    c.use(\set, {variableId()});
}

// ============================================================
// TYPE CHECKING: Verify user-defined types exist (Point 5)
// ============================================================

void collectType((Type) `integer`, Collector c) { }
void collectType((Type) `boolean`, Collector c) { }
void collectType((Type) `char`, Collector c) { }
void collectType((Type) `string`, Collector c) { }

void collectType(current:(Type) `<Id name>`, Collector c) {
    // User-defined type: verify it was declared (e.g., as a space)
    c.use(name, {variableId()});
}

void collectType((Type) `<Type from> -\> <Type to>`, Collector c) {
    collectType(from, c);
    collectType(to, c);
}

// ============================================================
// TYPEPAL CONFIGURATION
// ============================================================

TypePalConfig verilangConfig() = tconfig(
    isSubType = bool (AType a, AType b) { return a == b; },
    getTypeNamesAndRole = tuple[list[str] typeNames, set[IdRole] idRoles] (AType t) {
        switch (t) {
            case userType(str name): return <[name], {variableId()}>;
            default: return <[], {}>;
        }
    }
);

// ============================================================
// PUBLIC API
// ============================================================

TModel verilangTModelFromTree(Tree pt) {
    return collectAndSolve(pt, config = verilangConfig());
}

list[Message] checkVeriLang(loc file) {
    start[Program] pt = parse(#start[Program], file);
    TModel tm = verilangTModelFromTree(pt);
    return tm.messages;
}

list[Message] checkVeriLang(start[Program] pt) {
    TModel tm = verilangTModelFromTree(pt);
    return tm.messages;
}
