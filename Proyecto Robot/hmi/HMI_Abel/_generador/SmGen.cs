using System;
using System.CodeDom;
using System.Collections.Generic;
using System.IO;
using System.Runtime.Serialization.Formatters.Binary;

// Genera una pantalla ScreenMaker (.view = CodeCompileUnit serializado) con el
// mismo patron que usa el disenador de ScreenMaker (ver Samples\ExampleProject).
public class SmGen
{
    const string TPS = "ABB.Robotics.Tps.Windows.Forms.";
    string ns, cls;
    CodeTypeDeclaration type;
    CodeMemberMethod init;
    List<CodeStatement> creates = new List<CodeStatement>();
    List<CodeStatement> begins = new List<CodeStatement>();
    List<CodeStatement> body = new List<CodeStatement>();
    List<CodeStatement> formProps = new List<CodeStatement>();
    List<CodeStatement> ends = new List<CodeStatement>();
    List<string> topLevel = new List<string>();
    Dictionary<string, List<string>> children = new Dictionary<string, List<string>>();

    public SmGen(string ns, string cls) { this.ns = ns; this.cls = cls; }

    static CodeExpression This() { return new CodeThisReferenceExpression(); }
    static CodeExpression F(string name) { return new CodeFieldReferenceExpression(This(), name); }
    static CodeExpression P(CodeExpression o, string prop) { return new CodePropertyReferenceExpression(o, prop); }
    static CodeExpression Prim(object v) { return new CodePrimitiveExpression(v); }
    static CodeExpression TypeField(string type, string field) { return new CodeFieldReferenceExpression(new CodeTypeReferenceExpression(type), field); }
    static CodeExpression Pt(int x, int y) { return new CodeObjectCreateExpression("System.Drawing.Point", Prim(x), Prim(y)); }
    static CodeExpression Sz(int w, int h) { return new CodeObjectCreateExpression("System.Drawing.Size", Prim(w), Prim(h)); }
    static CodeExpression Font(string f) { return TypeField(TPS + "TpsFont", f); }

    void Assign(string ctl, string prop, CodeExpression v) { body.Add(new CodeAssignStatement(P(F(ctl), prop), v)); }

    void Header(string ctl)
    {
        body.Add(new CodeCommentStatement(" "));
        body.Add(new CodeCommentStatement(" " + ctl));
        body.Add(new CodeCommentStatement(" "));
    }

    void Declare(string ctl, string tpsType, string parent)
    {
        string full = TPS + tpsType;
        CodeMemberField fld = new CodeMemberField(full, ctl);
        fld.Attributes = MemberAttributes.Private;
        type.Members.Add(fld);
        creates.Add(new CodeAssignStatement(F(ctl), new CodeObjectCreateExpression(full)));
        if (string.IsNullOrEmpty(parent)) topLevel.Add(ctl);
        else children[parent].Add(ctl);
    }

    void Common(string ctl, int x, int y, int w, int h, string font)
    {
        Assign(ctl, "Font", Font(font));
        Assign(ctl, "Location", Pt(x, y));
        Assign(ctl, "Name", Prim(ctl));
        Assign(ctl, "Size", Sz(w, h));
    }

    public void Begin()
    {
        type = new CodeTypeDeclaration(cls);
        type.IsClass = true;
        type.TypeAttributes = System.Reflection.TypeAttributes.Public;
        type.BaseTypes.Add("ABB.Robotics.ScreenMaker.Windows.Forms.ScreenForm");
    }

    public void Group(string ctl, string title, int x, int y, int w, int h)
    {
        Declare(ctl, "GroupBox", null);
        children[ctl] = new List<string>();
        CodeExpressionStatement s = new CodeExpressionStatement(new CodeMethodInvokeExpression(F(ctl), "SuspendLayout"));
        s.UserData["statement-ordering"] = "begin";
        begins.Add(s);
        CodeExpressionStatement e = new CodeExpressionStatement(new CodeMethodInvokeExpression(F(ctl), "ResumeLayout", Prim(false)));
        e.UserData["statement-ordering"] = "end";
        ends.Add(e);
        Header(ctl);
        // los Controls.Add de los hijos se insertan al cerrar (EndGroup)
        groupProps[ctl] = new List<CodeStatement>();
        groupProps[ctl].Add(new CodeAssignStatement(P(F(ctl), "Font"), Font("Font10b")));
        groupProps[ctl].Add(new CodeAssignStatement(P(F(ctl), "Location"), Pt(x, y)));
        groupProps[ctl].Add(new CodeAssignStatement(P(F(ctl), "Name"), Prim(ctl)));
        groupProps[ctl].Add(new CodeAssignStatement(P(F(ctl), "Size"), Sz(w, h)));
        groupProps[ctl].Add(new CodeAssignStatement(P(F(ctl), "Title"), Prim(title)));
        groupMarker[ctl] = body.Count;
    }
    Dictionary<string, List<CodeStatement>> groupProps = new Dictionary<string, List<CodeStatement>>();
    Dictionary<string, int> groupMarker = new Dictionary<string, int>();

    public void Label(string ctl, string parent, string text, int x, int y, int w, int h, string font)
    {
        Declare(ctl, "TpsLabel", parent);
        Header(ctl);
        Common(ctl, x, y, w, h, font);
        Assign(ctl, "ForeColor", TypeField("System.Drawing.SystemColors", "ControlText"));
        Assign(ctl, "Multiline", Prim(true));
        Assign(ctl, "Title", Prim(text));
    }

    public void Button(string ctl, string parent, string text, int x, int y, int w, int h)
    {
        Declare(ctl, "Button", parent);
        Header(ctl);
        Common(ctl, x, y, w, h, "Font12b");
        Assign(ctl, "BackColor", TypeField("System.Drawing.SystemColors", "Control"));
        Assign(ctl, "Text", Prim(text));
    }

    public void Led(string ctl, string parent, string text, int x, int y, int w, int h, string signal)
    {
        Declare(ctl, "Led", parent);
        Header(ctl);
        body.Add(BindStmt(ctl, "Value", new CodeObjectCreateExpression("ABB.Robotics.DataBinding.SignalObject", Prim(signal))));
        Common(ctl, x, y, w, h, "Font9b");
        Assign(ctl, "ForeColor", TypeField("System.Drawing.SystemColors", "ControlText"));
        Assign(ctl, "Text", Prim(text));
    }

    public void NumRapid(string ctl, string parent, int x, int y, int w, int h, string task, string module, string var)
    {
        Declare(ctl, "NumEditor", parent);
        Header(ctl);
        body.Add(BindStmt(ctl, "Value", new CodeObjectCreateExpression("ABB.Robotics.DataBinding.RapidDataObject", Prim(task), Prim(module), Prim(var))));
        Common(ctl, x, y, w, h, "Font12b");
        Assign(ctl, "ForeColor", TypeField("System.Drawing.SystemColors", "ControlText"));
    }

    public void LabelRapid(string ctl, string parent, int x, int y, int w, int h, string task, string module, string var)
    {
        Declare(ctl, "TpsLabel", parent);
        Header(ctl);
        body.Add(BindStmt(ctl, "Title", new CodeObjectCreateExpression("ABB.Robotics.DataBinding.RapidDataObject", Prim(task), Prim(module), Prim(var))));
        Common(ctl, x, y, w, h, "Font10b");
        Assign(ctl, "BackColor", TypeField("System.Drawing.Color", "Gainsboro"));
        Assign(ctl, "ForeColor", TypeField("System.Drawing.SystemColors", "ControlText"));
        Assign(ctl, "Multiline", Prim(true));
        Assign(ctl, "Title", Prim(""));
    }

    static CodeStatement BindStmt(string ctl, string prop, CodeExpression dataObj)
    {
        CodeExpression src = new CodeObjectCreateExpression("ABB.Robotics.ScreenMaker.Windows.Forms.SingleBindingSource", dataObj);
        CodeExpression binding = new CodeObjectCreateExpression("System.Windows.Forms.Binding",
            Prim(prop), src, Prim("Value"), Prim(true),
            TypeField("System.Windows.Forms.DataSourceUpdateMode", "Never"));
        return new CodeExpressionStatement(new CodeMethodInvokeExpression(P(F(ctl), "DataBindings"), "Add", binding));
    }

    // Manejador con acciones SignalSet (5) / SignalReset (6), igual que el disenador
    public void Handler(string ctl, string evt, bool mouse, params string[] actions)
    {
        string mname = ctl + "_" + evt;
        string delegateType = mouse ? "System.Windows.Forms.MouseEventHandler" : "System.EventHandler";
        CodeAttachEventStatement att = new CodeAttachEventStatement(
            new CodeEventReferenceExpression(F(ctl), evt),
            new CodeDelegateCreateExpression(new CodeTypeReference(delegateType), This(), mname));
        att.UserData["System.Delegate"] = mouse ? typeof(System.Windows.Forms.MouseEventHandler) : typeof(EventHandler);
        body.Add(att);

        CodeMemberMethod m = new CodeMemberMethod();
        m.Name = mname;
        m.Attributes = MemberAttributes.Private | MemberAttributes.Final;
        m.Parameters.Add(new CodeParameterDeclarationExpression(typeof(object), "sender"));
        m.Parameters.Add(new CodeParameterDeclarationExpression(mouse ? "System.Windows.Forms.MouseEventArgs" : "System.EventArgs", "e"));
        CodeTryCatchFinallyStatement tc = new CodeTryCatchFinallyStatement();
        foreach (string a in actions)
        {
            // "set:DI_01" o "reset:DI_01"
            string[] p = a.Split(':');
            bool set = p[0] == "set";
            tc.TryStatements.Add(new CodeCommentStatement(set ? "Calling SignalSet" : "Calling SignalReset"));
            CodeExpression getSig = new CodeMethodInvokeExpression(
                new CodeTypeReferenceExpression("ABB.Robotics.ScreenMaker.Windows.Forms.DataManager"), "GetSignal",
                This(), Prim("IOSYSTEM/SIGNALS/" + p[1]));
            CodeExpression cast = new CodeCastExpression("ABB.Robotics.Controllers.IOSystemDomain.DigitalSignal", getSig);
            CodeExpressionStatement st = new CodeExpressionStatement(new CodeMethodInvokeExpression(cast, set ? "Set" : "Reset"));
            st.UserData["ActionType"] = set ? 5 : 6;
            st.UserData["Signal"] = "IOSYSTEM/SIGNALS/" + p[1] + ".Value";
            st.UserData[typeof(object)] = null;
            tc.TryStatements.Add(st);
        }
        CodeCatchClause cc = new CodeCatchClause("ex", new CodeTypeReference("System.Exception"));
        cc.Statements.Add(new CodeExpressionStatement(new CodeMethodInvokeExpression(
            new CodeTypeReferenceExpression(TPS + "GTPUMessageBox"), "Show",
            This(), Prim(null),
            new CodeMethodInvokeExpression(new CodeVariableReferenceExpression("ex"), "ToString"),
            Prim("Unexpected Error in " + mname),
            TypeField("System.Windows.Forms.MessageBoxIcon", "Hand"),
            TypeField("System.Windows.Forms.MessageBoxButtons", "OK"))));
        tc.CatchClauses.Add(cc);
        m.Statements.Add(tc);
        handlers.Add(m);
    }
    List<CodeMemberMethod> handlers = new List<CodeMemberMethod>();

    public CodeCompileUnit Finish(string formText)
    {
        CodeConstructor ctor = new CodeConstructor();
        ctor.Attributes = MemberAttributes.Public;
        ctor.Statements.Add(new CodeMethodInvokeExpression(This(), "InitializeComponent"));
        type.Members.Add(ctor);

        init = new CodeMemberMethod();
        init.Name = "InitializeComponent";
        init.Attributes = MemberAttributes.Private | MemberAttributes.Final;
        foreach (CodeStatement s in creates) init.Statements.Add(s);
        foreach (CodeStatement s in begins) init.Statements.Add(s);
        CodeExpressionStatement sl = new CodeExpressionStatement(new CodeMethodInvokeExpression(This(), "SuspendLayout"));
        sl.UserData["statement-ordering"] = "begin";
        init.Statements.Add(sl);

        // insertar propiedades de los GroupBox (con Controls.Add de sus hijos) en su marcador
        List<KeyValuePair<int, string>> marks = new List<KeyValuePair<int, string>>();
        foreach (KeyValuePair<string, int> kv in groupMarker) marks.Add(new KeyValuePair<int, string>(kv.Value, kv.Key));
        marks.Sort((a, b) => b.Key.CompareTo(a.Key));
        foreach (KeyValuePair<int, string> mk in marks)
        {
            List<CodeStatement> gp = new List<CodeStatement>();
            string g = mk.Value;
            foreach (string ch in children[g])
                gp.Add(new CodeExpressionStatement(new CodeMethodInvokeExpression(P(F(g), "Controls"), "Add", F(ch))));
            gp.AddRange(groupProps[g]);
            body.InsertRange(mk.Key, gp);
        }
        foreach (CodeStatement s in body) init.Statements.Add(s);

        init.Statements.Add(new CodeCommentStatement(" "));
        init.Statements.Add(new CodeCommentStatement(" " + cls));
        init.Statements.Add(new CodeCommentStatement(" "));
        init.Statements.Add(new CodeAssignStatement(P(This(), "BackColor"), TypeField("System.Drawing.SystemColors", "Window")));
        foreach (string c in topLevel)
            init.Statements.Add(new CodeExpressionStatement(new CodeMethodInvokeExpression(P(This(), "Controls"), "Add", F(c))));
        init.Statements.Add(new CodeAssignStatement(P(This(), "Text"), Prim(formText)));
        for (int i = topLevel.Count - 1; i >= 0; i--)
            init.Statements.Add(new CodeExpressionStatement(new CodeMethodInvokeExpression(P(This(), "Controls"), "SetChildIndex", F(topLevel[i]), Prim(0))));
        foreach (CodeStatement s in ends) init.Statements.Add(s);
        CodeExpressionStatement rl = new CodeExpressionStatement(new CodeMethodInvokeExpression(This(), "ResumeLayout", Prim(false)));
        rl.UserData["statement-ordering"] = "end";
        init.Statements.Add(rl);
        init.StartDirectives.Add(new CodeRegionDirective(CodeRegionMode.Start, "Windows Form Designer generated code"));
        init.EndDirectives.Add(new CodeRegionDirective(CodeRegionMode.End, ""));
        type.Members.Add(init);
        foreach (CodeMemberMethod m in handlers) type.Members.Add(m);

        CodeCompileUnit cu = new CodeCompileUnit();
        CodeNamespace globalNs = new CodeNamespace("");
        globalNs.Imports.Add(new CodeNamespaceImport("System"));
        globalNs.Imports.Add(new CodeNamespaceImport("ABB.Robotics.ScreenMaker.Windows.Forms"));
        globalNs.UserData["GenerateImports"] = false;
        cu.Namespaces.Add(globalNs);
        CodeNamespace n = new CodeNamespace(ns);
        n.Types.Add(type);
        cu.Namespaces.Add(n);
        return cu;
    }

    public static void Save(CodeCompileUnit cu, string path)
    {
        BinaryFormatter bf = new BinaryFormatter();
        using (FileStream fs = File.Create(path)) bf.Serialize(fs, cu);
    }
}
