module AST

data Program = program(Module \mod);

data Module = \module(str name, list[Import] imports, list[Definition] defs);

data Import = \import(str name);

data Definition
    = spaceDef(SpaceDef spaceDef)
    | operatorDef(OperatorDef operatorDef)
    | ruleDef(RuleDef ruleDef)
    | varDecl(VarDecl varDecl)
    | expressionDef(ExpressionDef expressionDef)
    ;

data SpaceDef
    = spaceDefWithParent(str name, str parent)
    | spaceDefNoParent(str name)
    | spaceDefTyped(str name, Type tp)
    | spaceDefTypedWithParent(str name, Type tp, str parent)
    ;

data OperatorDef
    = operatorDefWithAttrs(str name, Type tp, Type ret, AttributeList attrs)
    | operatorDefNoAttrs(str name, Type tp, Type ret)
    ;

data RuleDef = ruleDef(OperatorApp lhs, OperatorApp rhs);

data VarDecl = varDecl(list[VarItem] vars);

data VarItem = varItem(str name, Type tp);

data ExpressionDef
    = expressionDefWithAttrs(Expression expr, AttributeList attrs)
    | expressionDefNoAttrs(Expression expr)
    ;

data Type
    = typeInt()
    | typeBool()
    | typeChar()
    | typeStr()
    | typeUser(str name)
    | typeArrow(Type from, Type to)
    ;

data OperatorApp = operatorApp(str name, list[Expression] args);

data Expression
    = quantExpr(Quantifier q, Expression expr)
    | binaryExpr(BinaryExpr b)
    ;

data Quantifier
    = quantifierForall(str var, str \set)
    | quantifierExists(str var, str \set)
    ;

data BinaryExpr = binaryExpr(SimpleExpr first, list[tuple[BinOp op, SimpleExpr expr]] rest);

data SimpleExpr
    = operatorApp(OperatorApp app)
    | identifier(str name)
    | intLit(int n)
    | floatLit(real f)
    | boolLit(bool b)
    | charLit(str c)
    | stringLit(str s)
    | parenExpr(Expression expr)
    ;

data BinOp
    = \and() | \or() | \neg()
    | eq() | imp() | arrow() | \in()
    | lt() | gt() | lte() | gte() | neq()
    | add() | sub() | mul() | div() | pow() | \mod()
    ;

data AttributeList = attributeList(list[Attribute] attrs);

data Attribute
    = attrSimple(str name)
    | attrKeyVal(str key, str val)
    ;
