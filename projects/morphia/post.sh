#! /bin/bash

set -e

cd build/morphia/src/test/java/dev/morphia

# Morphia's tests use the internal datastore on purpose: its Mapper, codec registry, index and validation methods, which
# 3.0 keeps only on the internal MorphiaDatastore. The recipe marks each of these calls, since a user has no public
# replacement. Cast just those calls to the internal type, so that any other call the recipe didn't migrate still fails.
INTERNAL='\b(getDs\(\)|datastore|ds|copied)\.(getMapper|getCodecRegistry|applyIndexes|applyDocumentValidations|enableValidation)\('
for file in $(grep -rlE "$INTERNAL" .)
do
  sed -i -E "s/$INTERNAL/((MorphiaDatastore) \1).\2(/g" $file
  grep -q '^import dev.morphia.MorphiaDatastore;' $file || sed -i '0,/^import dev\.morphia\./s//import dev.morphia.MorphiaDatastore;\n&/' $file
done
# fail here, rather than in the build, if the sources these edits expect have changed
grep -q '((MorphiaDatastore) getDs()).getMapper()' test/TestBase.java

cd test
# DatastoreImpl's copy constructor is MorphiaDatastore's in 3.0
sed -i 's/new Datastore(getDs())/new MorphiaDatastore((MorphiaDatastore) getDs())/' TestDatastore.java
grep -q 'new MorphiaDatastore((MorphiaDatastore) getDs())' TestDatastore.java
# 3.0's Mapper resolves a class from the discriminator value rather than the document
sed -i 's/mapper.getClass(document)/mapper.getClass(document.getString(mapper.getConfig().discriminatorKey()))/' TestBase.java
grep -q 'mapper.getClass(document.getString(' TestBase.java

# execute(Target.class) on an aggregation held in a variable: the recipe marks it, and this is the hand migration the mark
# asks for, the target type moved to where each aggregation is created
python3 - <<'PY'
import re

def edit(path, *steps):
    with open(path) as f:
        source = f.read()
    for pattern, replacement, count in steps:
        source, made = re.subn(pattern, replacement, source, count=count)
        assert made == (count or made) and made, f"{path}: {pattern} matched {made} times"
    with open(path, 'w') as f:
        f.write(source)

edit('aggregation/stages/TestAdd.java',
     (r'Aggregation<Sales> pipeline', 'Aggregation<Document> pipeline', 1),
     (r'\.aggregate\(Sales\.class\)', '.aggregate(Sales.class, Document.class)', 1))
edit('aggregation/stages/TestProjection.java',
     (r'Aggregation<Book> pipeline', 'Aggregation<ProjectedBook> pipeline', 1),
     # the third aggregation reads Documents, so it gets a variable of its own
     (r'(?s)(.*)pipeline = getDs\(\)\.aggregate\(Book\.class\)',
      r'\1Aggregation<Document> documents = getDs().aggregate(Book.class, Document.class)', 1),
     (r'(?s)(.*)pipeline\.iterator\(\)', r'\1documents.iterator()', 1),
     (r'aggregate\(Book\.class\)', 'aggregate(Book.class, ProjectedBook.class)', 2))
PY
