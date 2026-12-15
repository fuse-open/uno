using Uno.Collections;
using Uno.IO;
using Uno.Text;
using Uno;

namespace Uno.Data.Xml
{
    public class XmlAttribute : XmlNode
    {
        public XmlAttribute()
        {
            NodeType = XmlNodeType.Attribute;
        }

        public XmlAttribute(string name, string value)
                    : base (name, XmlNodeType.Attribute, new XmlValue(value))
        {
        }

        public XmlAttribute NextSibling { get; internal set; }

        [WeakReference]
        XmlAttribute _previousSibling;
        public XmlAttribute PreviousSibling
        {
            get { return _previousSibling; }
            internal set { _previousSibling = value; }
        }

        public XmlAttribute Clone()
        {
            return new XmlAttribute(Name, Value.AsString());
        }

        public override string ToString()
        {
            return Name + "=\"" + Value.AsString() + "\"";
        }
    }
}
