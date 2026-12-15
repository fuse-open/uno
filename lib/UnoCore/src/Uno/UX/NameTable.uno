using Uno.Collections;

namespace Uno.UX
{
    public sealed class NameTable
    {
        public static readonly NameTable Empty = new NameTable(null, new string[0]);

        public readonly string[] Entries;

        readonly IList<object> _objects;
        public IList<object> Objects { get { return _objects; } }

        IList<Property> _properties = new List<Property>();
        public IList<Property> Properties
        {
            get { return _properties ?? ParentTable.Properties; }
            set { _properties = value; }
        }

        public object this[string key]
        {
            get
            {
                for (var i = 0; i < Entries.Length; i++)
                    if (Entries[i] == key) return Objects[i];

                if (ParentTable != null) return ParentTable[key];

                return null;
            }
        }

        [WeakReference]
        object _this;
        public object This
        {
            get { return _this ?? (ParentTable != null ? ParentTable.This : null); }
            set { _this = value; }
        }

        public readonly NameTable ParentTable;

        public NameTable(NameTable parentTable, string[] entries)
        {
            ParentTable = parentTable;
            Entries = entries;
            _objects = new List<object>();
        }

        public NameTable(NameTable parentTable, string[] entries, bool[] weakEntries)
        {
            ParentTable = parentTable;
            Entries = entries;
            _objects = new NameTableObjects(weakEntries);
        }
    }

    public sealed class NameTableObjects: IList<object>
    {
        sealed class Entry
        {
            public object Strong;
            [WeakReference]
            public object Weak;
            public object Value { get { return Strong ?? Weak; } }
        }

        readonly bool[] _weak;
        readonly List<Entry> _entries = new List<Entry>();

        public NameTableObjects(bool[] weak)
        {
            _weak = weak;
        }

        Entry Make(int index, object item)
        {
            var e = new Entry();
            if (_weak != null && index < _weak.Length && _weak[index])
                e.Weak = item;
            else
                e.Strong = item;
            return e;
        }

        public void Add(object item) { _entries.Add(Make(_entries.Count, item)); }
        public void Insert(int index, object item) { _entries.Insert(index, Make(index, item)); }
        public void RemoveAt(int index) { _entries.RemoveAt(index); }
        public void Clear() { _entries.Clear(); }
        public int Count { get { return _entries.Count; } }
        public object this[int index] { get { return _entries[index].Value; } }

        public int IndexOf(object item)
        {
            for (int i = 0; i < _entries.Count; i++)
            {
                var v = _entries[i].Value;
                if (v == null ? item == null : v.Equals(item)) return i;
            }
            return -1;
        }

        public bool Contains(object item) { return IndexOf(item) != -1; }

        public bool Remove(object item)
        {
            var i = IndexOf(item);
            if (i == -1) return false;
            _entries.RemoveAt(i);
            return true;
        }

        public IEnumerator<object> GetEnumerator()
        {
            var values = new List<object>();
            for (int i = 0; i < _entries.Count; i++)
                values.Add(_entries[i].Value);
            return ((IEnumerable<object>)values).GetEnumerator();
        }
    }

    /** Makes the UX compiler automatically assign a valid `NameTable` instance to the decorated property. */
    public sealed class UXAutoNameTableAttribute: Attribute {}
    /** Makes the UX compiler automatically assign the full qualified name of the current `ux:Class` to the decorated property. */
    public sealed class UXAutoClassNameAttribute: Attribute {}

    /** When used on an attached property X, this makes the UX compiler automatically assign a valid NameTable instance
        to the `targetProp` if the property X is assigned a value in UX markup. */
    public sealed class UXAuxNameTableAttribute: Attribute
    {
        public UXAuxNameTableAttribute(string targetProp) {}
    }
}