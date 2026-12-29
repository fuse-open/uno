namespace Uno.IO
{
    // Build keys are written to disk, so string.GetHashCode() is unsuitable here.
    public static class StableHash
    {
        public static int Get(string value)
        {
            if (value == null)
                return -1;

            unchecked
            {
                uint hash = 2166136261u;
                foreach (char c in value)
                {
                    hash = (hash ^ (byte)c) * 16777619u;
                    hash = (hash ^ (byte)(c >> 8)) * 16777619u;
                }

                return (int)hash;
            }
        }
    }
}
