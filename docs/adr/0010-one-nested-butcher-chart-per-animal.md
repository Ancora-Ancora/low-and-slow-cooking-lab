---
status: accepted
---

# One nested butcher chart per animal, areas computed in the frontend

Binds: `be`, `fe`. Supersedes in part ADR-0007 (one SVG per butcher chart, chart keyed by animal and butchery style) and ADR-0008 (a custom cut has no area).

Each animal has a single butcher chart; the American/Italian split and the chart picker go. Cuts nest on levels: level 1 divides the animal, and a cut can be divided further by one or more **sectionings**, each an ordered set of sub-cuts (crosswise slices front to back, or lengthwise strips). Where the two butchery traditions divide the same area differently, their divisions become alternative sectionings of that area; where they agree (brisket and punta di petto) they become one cut with several names. Every cut, at any level, can own cooks.

The backend stores the structure only: for each cut its parent, its sectioning and its place in it, and, for a custom cut, the point the user chose. The frontend computes the areas deterministically from that structure: level-1 areas of catalog animals stay hand-drawn SVGs bundled with the app, a custom animal gets a generic silhouette with a default set of base cuts, and every sub-cut area is a strip of its parent's area, ordered within its sectioning. The user never draws a shape: placing or moving a custom cut means pointing at the chart. The catalog stays closed and changes only with a release; it ships level 1 plus the sectionings of all four catalog animals, and the well-known sub-cuts of beef and pork.

Existing data is migrated, not reset: the cuts of the two charts of an animal are merged into one chart through a correspondence table (a cut keeps every former name), and cooks keep their cut.

## Considered Options

- Polygons stored in the backend for every area: any shape is possible, but the server must store and validate geometry, and every catalog change means editing coordinates.
- Keep one chart per butchery style and add levels inside each: no merge, but the same piece stays two cuts with two cook histories, which the user does not want.
- Only level 1 in the catalog, every sub-cut added by the user: a smaller catalog, but zooming into a cut shows nothing until the user fills it in.
