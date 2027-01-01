#! /bin/bash

set -e

FILE=build/javabot/src/main/kotlin/javabot/config/DomainProducers.kt

# javabot creates its indexes one entity at a time through DatastoreImpl's Mapper, which 3.0 has no public replacement
# for. The recipe marks that loop; this is the hand migration the mark asks for: let Morphia apply the indexes itself.
grep -q 'createIndexes(datastore' $FILE
grep -q 'getMapper() was internal' $FILE
sed -i -e '/^\s*createIndexes(datastore/d' \
  -e '/^\s*\/\/ one collection at a time/,/^    }$/d' \
  -e 's/^\(\s*\)\.enablePolymorphicQueries(true)$/&\n\1.applyIndexes(true)/' \
  $FILE
# fail here, rather than in the build, if the sources these edits expect have changed: the loop is gone, and the
# deletion stopped at its end, before the producers that follow it
if grep -q 'createIndexes\|\.mapper' $FILE
then
  echo "the index loop is still in $FILE"
  exit 1
fi
grep -q '\.applyIndexes(true)' $FILE
grep -q 'fun datastore(' $FILE
grep -q 'fun bitly(' $FILE
