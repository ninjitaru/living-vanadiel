// Measures how far it is on foot between points of a zone. Built and used by tools/build_walks.py.
//
// Input:  "zone <navmesh file> <arrivals> <exits>", then one "x y z" line for each arrival and each exit.
// Output: one line for each arrival, with the yalms to each exit. -1 if there is no way, -2 if a point is off the map.

#include <DetourNavMesh.h>
#include <DetourNavMeshQuery.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

namespace
{

constexpr int            kMagic    = 'M' << 24 | 'S' << 16 | 'E' << 8 | 'T';
constexpr int            kMaxNodes = 65535;
constexpr int            kMaxPath  = 16384;
constexpr unsigned short kDisabled = 0x0010;

struct SetHeader
{
    int             magic;
    int             version;
    int             tiles;
    dtNavMeshParams params;
};

struct TileHeader
{
    dtTileRef ref;
    int       size;
};

using Point = std::array<float, 3>;

struct Spot
{
    dtPolyRef poly{};
    Point     pos{};
};

auto load(const std::string& path) -> dtNavMesh*
{
    std::ifstream file(path, std::ios::binary);
    SetHeader     header{};
    if (!file.read(reinterpret_cast<char*>(&header), sizeof(header)) || header.magic != kMagic)
    {
        return nullptr;
    }

    auto* mesh = dtAllocNavMesh();
    mesh->init(&header.params);
    for (int i = 0; i < header.tiles; ++i)
    {
        TileHeader tile{};
        if (!file.read(reinterpret_cast<char*>(&tile), sizeof(tile)) || !tile.ref || !tile.size)
        {
            break;
        }

        auto* data = static_cast<unsigned char*>(dtAlloc(tile.size, DT_ALLOC_PERM));
        file.read(reinterpret_cast<char*>(data), tile.size);
        mesh->addTile(data, tile.size, DT_TILE_FREE_DATA, tile.ref, nullptr);
    }

    return mesh;
}

auto readPoints(const int count) -> std::vector<Point>
{
    std::vector<Point> points(count);
    for (auto& point : points)
    {
        std::cin >> point[0] >> point[1] >> point[2];

        // The game and the navmesh have opposite Y and Z
        point[1] = -point[1];
        point[2] = -point[2];
    }

    return points;
}

auto find(const dtNavMeshQuery& query, const dtQueryFilter& filter, const Point& point) -> Spot
{
    // Zone lines often lie just outside of the walkable part
    for (const float reach : { 2.5f, 8.0f, 20.0f })
    {
        const float extents[3] = { reach, reach * 2.0f, reach };
        Spot        spot;
        query.findNearestPoly(point.data(), extents, &filter, &spot.poly, spot.pos.data());
        if (spot.poly)
        {
            return spot;
        }
    }

    return {};
}

// Whether a straight piece of the path goes through a door
auto passes(const float* a, const float* b, const Point& door) -> bool
{
    const float x      = b[0] - a[0];
    const float z      = b[2] - a[2];
    const float square = x * x + z * z;
    float       along  = 0.0f;
    if (square > 0.0f)
    {
        along = std::clamp(((door[0] - a[0]) * x + (door[2] - a[2]) * z) / square, 0.0f, 1.0f);
    }

    return std::hypot(door[0] - a[0] - along * x, door[2] - a[2] - along * z) < 3.0f &&
           std::abs(door[1] - a[1] - along * (b[1] - a[1])) < 5.0f;
}

// passed gets the numbers of the doors on the way
auto measure(const dtNavMeshQuery& query, const dtQueryFilter& filter, const Spot& from, const Spot& to, const std::vector<Point>& doors, std::string& passed) -> float
{
    static std::vector<dtPolyRef> polys(kMaxPath);
    static std::vector<float>     corners(kMaxPath * 3);

    if (!from.poly || !to.poly)
    {
        return -2.0f;
    }

    int count = 0;
    query.findPath(from.poly, to.poly, from.pos.data(), to.pos.data(), &filter, polys.data(), &count, kMaxPath);

    int points = 0;
    query.findStraightPath(from.pos.data(), to.pos.data(), polys.data(), count, corners.data(), nullptr, nullptr, &points, kMaxPath);
    if (points == 0)
    {
        return -1.0f;
    }

    // Stopping a few steps short still sets off the zone line
    const float* end = &corners[(points - 1) * 3];
    if (std::hypot(end[0] - to.pos[0], end[2] - to.pos[2]) > 10.0f || std::abs(end[1] - to.pos[1]) > 6.0f)
    {
        return -1.0f;
    }

    float length = 0.0f;
    for (int i = 1; i < points; ++i)
    {
        const float* a = &corners[(i - 1) * 3];
        const float* b = &corners[i * 3];
        length += std::hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]);
    }

    for (size_t door = 0; door < doors.size(); ++door)
    {
        for (int i = 1; i < points; ++i)
        {
            if (passes(&corners[(i - 1) * 3], &corners[i * 3], doors[door]))
            {
                passed += (passed.empty() ? ":" : ",") + std::to_string(door);
                break;
            }
        }
    }

    return length;
}

} // namespace

auto main() -> int
{
    std::string word;
    std::string path;
    int         arrivals = 0;
    int         exits    = 0;
    int         doors    = 0;
    while (std::cin >> word >> path >> arrivals >> exits >> doors)
    {
        const auto from = readPoints(arrivals);
        const auto to   = readPoints(exits);
        const auto shut = readPoints(doors);

        dtQueryFilter filter;
        filter.setIncludeFlags(0xFFFF);
        filter.setExcludeFlags(kDisabled);

        dtNavMeshQuery query;
        auto*          mesh = load(path);
        if (mesh != nullptr)
        {
            query.init(mesh, kMaxNodes);
        }

        for (const auto& start : from)
        {
            for (const auto& end : to)
            {
                std::string passed;
                float       yalms = -2.0f;
                if (mesh != nullptr)
                {
                    yalms = measure(query, filter, find(query, filter, start), find(query, filter, end), shut, passed);
                }

                std::printf("%.0f%s ", yalms, passed.c_str());
            }

            std::printf("\n");
        }

        dtFreeNavMesh(mesh);
    }

    return 0;
}
