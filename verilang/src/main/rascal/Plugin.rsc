module Plugin

import ParseTree;
import util::Reflective;
import util::IDEServices;
import util::LanguageServer;
import Syntax;
import Checker;

PathConfig pcfg = getProjectPathConfig(|project://verilang|);

set[LanguageService] contribs() = {
    parser(start[Program] (str program, loc src) {
        return parse(#start[Program], program, src);
    }),
    analyzer(verilangTModelFromTree)
};

void main() {
    registerLanguage(
        language(pcfg, "Verilang", {"vl"}, "Plugin", "contribs")
    );
}
