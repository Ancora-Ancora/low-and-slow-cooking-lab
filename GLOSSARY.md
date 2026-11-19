# Low & Slow Cooking Lab

A personal lab for low and slow cooking: for each cut of meat it keeps the ways it has been cooked, with their parameters and notes.

## Language

### Meat catalog

**Animal**:
A kind of animal whose meat can be cooked, such as pork or beef.
_Avoid_: Species, meat type, category

**Butchery style**:
A tradition of dividing an animal into cuts, such as Italian or American; the same area of an animal is cut differently in each style.
_Avoid_: Convention, standard, system, country

**Butcher chart**:
One animal divided into its cuts in one butchery style, drawn as a picture with each cut marked by its number. A custom animal has a single butcher chart with no style and no picture.
_Avoid_: Diagram, map, cut chart

**Cut**:
A part of an animal as one butchery style divides it, identified by its number on that butcher chart. Overlapping cuts of two styles, such as brisket and punta di petto, are different cuts. Offal and the whole animal are cuts too, numbered after the others but with no area on the picture.
_Avoid_: Piece, meat, part, product

**Composite cut**:
A cut made of several cuts of the same butcher chart, such as a chicken leg made of thigh and drumstick; it has no area of its own, and its picture shows the areas of its parts.
_Avoid_: Combo, bundle, multi-cut

**Catalog**:
The animals, butchery styles, butcher charts and cuts that come with the app and are the same for every user.
_Avoid_: Master data, reference data

**Custom animal**:
An animal that one user adds because the catalog lacks it; only that user sees it.
_Avoid_: User animal, new animal, personal animal

**Custom cut**:
A cut that one user adds because the catalog lacks it; only that user sees it. It has a number after the cuts already there but no area on the picture.
_Avoid_: User cut, personal piece, free-text cut

**Cut number**:
The number that marks a cut on its butcher chart and orders the cuts of that chart.
_Avoid_: Code, position, index

### Cooking

**Cook**:
One way of cooking a cut, owned by one user: its parameters and notes, kept up to date each time it is cooked again.
_Avoid_: Recipe, session, log entry, run

**Cooking method**:
How a cook is cooked, such as sous-vide or smoker, named freely by its user; methods that differ only in letter case or spacing are the same method.
_Avoid_: Technique, style, equipment

**Favorite**:
A cook the user has marked to keep at the top of the custom order.
_Avoid_: Pinned, starred, bookmark

**Last cooked**:
The day a cook was last cooked; it moves only when the user says they cooked it again, not when they edit it.
_Avoid_: Last modified, updated at, last used

**Rating**:
The user's score for how well a cook turned out.
_Avoid_: Vote, score, stars, grade
