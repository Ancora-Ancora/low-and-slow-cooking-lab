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
The picture of one animal divided into its cuts in one butchery style, each cut marked with its number.
_Avoid_: Diagram, map, cut chart

**Cut**:
A part of an animal as one butchery style divides it, identified by its number on that butcher chart. Overlapping cuts of two styles, such as brisket and punta di petto, are different cuts. Offal and the whole animal are cuts too, numbered after the others but with no area on the picture.
_Avoid_: Piece, meat, part, product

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
