#!/bin/bash
# How often does a party of one player and five adventurers win? Runs scripts/tests/benchmarks/adventurer_fights.lua and adds up
# the results.
#
# tools/adventurer_fights.sh [pattern] [fights of each kind]
#   pattern  which fights, like "boss" or "Waraxe". All of them without it.
#
# The other settings are in the benchmark itself, like XI_FIGHTS_OLDER=5. Needs a built xi_test and a test database.

cd "$(dirname "$0")/.." || exit 1
export XI_RUN_BENCHMARKS=1
export XI_FIGHTS_ONLY=${1:-}
export XI_FIGHTS_REPEATS=${2:-4}

log=$(mktemp)
trap 'rm -f "$log"' EXIT

# The C++ tests run first, and a random one of them stops everything now and then
for _ in 1 2 3; do
    ./xi_test --keep-going --file adventurer_fights > "$log" 2>&1
    grep -aq '\[FIGHT\]' "$log" && break
done

grep -a '\[FIGHT\]' "$log" | awk '
{
    line = substr($0, index($0, "name=") + 5)
    split(line, part, "|")
    name = part[1]
    if (!(name in fights))
    {
        order[++kinds] = name
    }

    fights[name]++
    for (i in part)
    {
        split(part[i], pair, "=")
        sum[name, pair[1]] += pair[2]
    }
}

END {
    if (kinds == 0)
    {
        print "No fights. Is xi_test built, and is the database there?"
        exit 1
    }

    printf "%-32s %9s %8s %8s %8s\n", "", "won", "seconds", "deaths", "on tank"
    for (i = 1; i <= kinds; i++)
    {
        name = order[i]
        n    = fights[name]
        won  = sum[name, "won"]
        printf "%-32s %4d/%-4d %8d %8.1f %7d%%\n", name, won, n, sum[name, "time"] / n, sum[name, "deaths"] / n, sum[name, "onTank"] / n

        group = name
        sub(/[0-9].*/, "", group)
        wins[group]  += won
        total[group] += n
    }

    for (group in total)
    {
        printf "%-32s %4d/%-4d = %d%%\n", group, wins[group], total[group], wins[group] * 100 / total[group]
    }
}'
