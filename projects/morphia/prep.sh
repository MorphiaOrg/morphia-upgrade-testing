#! /bin/bash

set -e

ROOT_DIR=$(pwd)/projects/morphia
cd build/morphia/

if [ -d core ]
then
  rm -rf src
  git mv core/src  .
  for folder in */pom.xml
  do
    rm -rf $( dirname $folder )
  done
  rm -rf docs design
  git rm -rfq src/main/java
  find . -name "*.json" -delete
  sed -i 's/new Mapper(mapper)/mapper.copy()/g' src/test/java/dev/morphia/test/mapping/TestMapper.java
  # DatastoreImpl's constructor is internal: build it the way users do so only the type change is left to the recipe
  sed -i -e 's/new DatastoreImpl(mongoClient, morphiaConfig)/(DatastoreImpl) Morphia.createDatastore(mongoClient, morphiaConfig)/' \
    -e 's/^import dev.morphia.DatastoreImpl;/&\nimport dev.morphia.Morphia;/' \
    src/test/java/dev/morphia/test/MorphiaContainer.java
  cp ${ROOT_DIR}/core-pom.xml pom.xml
  cp ${ROOT_DIR}/rewrite.yml rewrite.yml
  # stage the pruned tree so a plain `git diff` after the rewrite shows only what the recipes changed
  git add -A
fi
