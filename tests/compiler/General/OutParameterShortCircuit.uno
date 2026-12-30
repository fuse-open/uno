class OutParameterShortCircuit
{
    static bool TryGet(out OutParameterShortCircuit value)
    {
        value = new OutParameterShortCircuit();
        return true;
    }

    static bool Matches(OutParameterShortCircuit expected)
    {
        OutParameterShortCircuit current;
        return expected != null && TryGet(out current) && current == expected;
    }

    static bool MatchesOrIsNull(OutParameterShortCircuit expected)
    {
        OutParameterShortCircuit current;
        return expected == null || TryGet(out current) && current == expected;
    }

    static bool StillUnassigned(OutParameterShortCircuit expected)
    {
        OutParameterShortCircuit current;
        if (expected != null && TryGet(out current)) {}
        return current == expected; // $E4511
    }
}
