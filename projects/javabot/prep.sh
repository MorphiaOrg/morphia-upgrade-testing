#! /bin/bash

set -e

cd build/javabot/

# rewrite-maven-plugin parses Kotlin sources added with build-helper-maven-plugin (which javabot's parent does) without
# type information, so no recipe step matches them (MorphiaOrg/morphia#4757). javabot has no Java sources, so this is the
# workaround the migration guide gives users: point the source directories at the Kotlin ones.
if ! grep -q '<sourceDirectory>' pom.xml
then
  sed -i '0,/<build>/s||<build>\n        <sourceDirectory>src/main/kotlin</sourceDirectory>\n        <testSourceDirectory>src/test/kotlin</testSourceDirectory>|' pom.xml
fi
