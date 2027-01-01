#! /bin/bash

mvn -e \
     org.openrewrite.maven:rewrite-maven-plugin:run \
		 -Drewrite.recipeArtifactCoordinates=dev.morphia.morphia:morphia-rewrite:3.0.0-SNAPSHOT \
		 -Drewrite.activeRecipes=dev.morphia.UpgradeToMorphia30 \
		 -Drewrite.recipeChangeLogLevel=DEBUG \
     -Drewrite.exportDatatables=true \
     -Drewrite.exclusions=target/generated-*
