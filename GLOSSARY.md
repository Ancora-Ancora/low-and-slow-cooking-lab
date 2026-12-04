# Low & Slow Cooking Lab

A personal lab for low and slow cooking: for each cut of meat it keeps the ways it has been cooked, with their parameters and notes.

## Language

### Meat catalog

**Animal**:
A kind of animal whose meat can be cooked, such as pork or beef.
_Avoid_: Species, meat type, category

**Butcher chart**:
An animal divided into its cuts, drawn as a picture; each animal has exactly one, whose cuts nest on levels.
_Avoid_: Diagram, map, cut chart, American chart, Italian chart

**Cut**:
A part of an animal on its butcher chart, at any level, that can be cooked on its own. The same piece called differently in two countries or regions is one cut with several cut names. Offal and the whole animal are cuts too, with no area on the picture.
_Avoid_: Piece, meat, part, product

**Level**:
How deep a cut sits on its butcher chart: level 1 divides the animal, and each sub-cut sits one level below the cut it divides.
_Avoid_: Depth, tier, layer

**Sub-cut**:
A cut that divides another cut, its parent, within one sectioning of the parent. The parent stays a cut that can be cooked whole.
_Avoid_: Child cut, sub-piece, portion

**Sectioning**:
One way of dividing a cut into sub-cuts, such as the loin crosswise (rib steak, T-bone, porterhouse) or lengthwise (sirloin, fillet). A cut can have several sectionings; sub-cuts of different sectionings overlap, and the chart shows one sectioning at a time.
_Avoid_: Split, division, butchery style

**Cut name**:
One of the names of a cut, optionally tied to the country or region that uses it, such as rosticciana in Tuscany. One of them is the default name, shown wherever the cut appears; any of them finds the cut.
_Avoid_: Alias, synonym, label, translation

**Composite cut**:
A cut made of several cuts of the same butcher chart, such as a chicken leg made of thigh and drumstick; it has no area of its own, and its picture shows the areas of its parts.
_Avoid_: Combo, bundle, multi-cut

**Catalog**:
The animals, butcher charts and cuts that come with the app and are the same for every user.
_Avoid_: Master data, reference data

**Custom animal**:
An animal that one user adds because the catalog lacks it; only that user sees it.
_Avoid_: User animal, new animal, personal animal

**Custom cut**:
A cut that one user adds because the catalog lacks it; only that user sees it. The user points at where it sits on the butcher chart, and the system draws its area there.
_Avoid_: User cut, personal piece, free-text cut

**Cut number**:
The number that marks a cut on its butcher chart and orders the cuts of that chart.
_Avoid_: Code, position, index

### Cooking

**Cook**:
One way of cooking a cut, owned by one user and identified by its cut, cooking method, cooking temperature, core temperature and cooking time. Cooking it again with the same five adds a cooking session; changing any of them makes another cook of the same cut. A cook always has at least one cooking session. Its notes describe how it is cooked every time; what was particular about one time belongs to that cooking session. A cut's cooks are numbered within that cut; a cook's number never changes and is never given to another cook of that cut.
_Avoid_: Recipe, session, log entry, run, variant

**Cooking session**:
One time a user cooked a cook: its day, the weight of the piece, its rating and what was particular about that time.
_Avoid_: Cook, run, attempt, occurrence, log entry

**Cooking method**:
How a cook is cooked, such as sous-vide or smoker, named freely by its user; methods that differ only in letter case or spacing are the same method.
_Avoid_: Technique, style, equipment

**Favorite**:
A cook the user has marked to keep at the top of the custom order.
_Avoid_: Pinned, starred, bookmark

**Last cooked**:
The day of a cook's latest cooking session; editing the cook does not move it.
_Avoid_: Last modified, updated at, last used

**Rating**:
The user's score for how a cooking session turned out, which a session may lack; a cook's rating is the average of its rated sessions, and a cook with none is unrated.
_Avoid_: Vote, score, stars, grade
