import _ from "lodash";
import shortid from "shortid";
import { weaveTopics } from "topic-weaver";

import {
  OAVP_OBJECT_PROPERTIES,
  OBJECT_NAME_AND_PROPERTIES_DELIMITER,
  OBJECT_NAME_AND_TAGS_DELIMITER,
  OVERRIDE_VALUES_DELIMITER,
  PROPERTY_VALUE_DELIMITER,
  SINGLE_LINE_PARAMETER_SET_DELIMITER,
  DEFAULT_CONCEPT_MAP_GENERATOR_FILTER_SET
} from "./constants.mjs";

import { getConceptMaps } from "./services/concept-maps/index.mjs";
import { setGeneratorObject } from "./services/session/index.mjs";

export const rand = (start, end, cacheId) => {
  if (!rand.cache) {
    rand.cache = {};
  }

  const generateRandomInteger = () =>
    Math.floor(Math.random() * (end - start + 1)) + start;

  if (cacheId !== undefined) {
    if (rand.cache[cacheId] !== undefined) {
      return rand.cache[cacheId];
    } else {
      const randomValue = generateRandomInteger();

      rand.cache[cacheId] = randomValue;

      return randomValue;
    }
  } else {
    const randomValue = generateRandomInteger();
    return randomValue;
  }
};

export const clearCache = () => {
  rand.cache = {};
}

export const getOverridesFromParameterSet = singleLineParameterSet => {
  const [objectNameAndTags, valuesMapping] = singleLineParameterSet.split(
    OBJECT_NAME_AND_PROPERTIES_DELIMITER,
  );

  const [objectName, ...objectTags] = objectNameAndTags.split(
    OBJECT_NAME_AND_TAGS_DELIMITER,
  );

  const overrides = [];

  valuesMapping
    .split(OVERRIDE_VALUES_DELIMITER)
    .filter((value) => value.length > 0)
    .forEach((valueMapping) => {
      const [property, value] = valueMapping.split(PROPERTY_VALUE_DELIMITER);

      const objectProperty = _.find(OAVP_OBJECT_PROPERTIES, { property });

      if (objectProperty === null || objectProperty === undefined) {
        console.log(
          `[ oavp-webui:error ] Cannot match property: ${property}`,
        );
      } else {
        const isString =
          _.find(OAVP_OBJECT_PROPERTIES, { property }).type === "String";
        const overrideValue = isString ? value : eval(value);

        overrides.push({
          property,
          value: overrideValue,
          eval: value,
          type:
            _.find(OAVP_OBJECT_PROPERTIES, { property }).type || "String",
        });
      }
    });

  return { overrides, objectName, objectTags };
};

export const buildObjectString = (encodedParameters) => {
  const output = [];

  const singleLineParameterSets = encodedParameters.split(
    SINGLE_LINE_PARAMETER_SET_DELIMITER,
  );

  singleLineParameterSets.forEach((singleLineParameterSet, index) => {
    const { overrides, objectName, objectTags } = getOverridesFromParameterSet(
      singleLineParameterSet
    );

    output.push(
      `objects.add("${objectName}${objectTags.length > 0 ? `_${objectTags.join("_")}` : ""
      }_${shortid.generate()}", "${objectName}")`,
    );

    OAVP_OBJECT_PROPERTIES.forEach(({ property, defaultValue, type }) => {
      const override = _.find(overrides, { property });

      const isString = type === "String";

      if (override) {
        output.push(
          `.set("${override.property}", ${isString ? `"${override.value}"` : override.value
          })`,
        );
      } else {
        output.push(
          `.set("${property}", ${isString ? `"${defaultValue}"` : defaultValue})`,
        );
      }
    });

    output.push(
      `;${index === singleLineParameterSets.length - 1 ? "" : "\n  "}`,
    );
  });

  return output.join("");
};

export const buildTemplatedSketch = ({ setupSketch }) => `void setupSketch() {
  ${setupSketch}
}

void setupSketchPostEditor() {}
void updateSketch() {}
void drawSketch() {}
`;

export const getAllEncodedParameters = options => {
  let allEncodedParameters = [];
  let allIssues = [];

  const conceptMaps = getConceptMaps();
  const hasConceptMapFilters = options?.conceptMaps?.length > 0;
  const filterSet = hasConceptMapFilters ? options.conceptMaps : DEFAULT_CONCEPT_MAP_GENERATOR_FILTER_SET;

  const selectedConceptMaps = _.filter(conceptMaps, (_, conceptMapName) => {
    const containsConceptMap = filterSet.includes(conceptMapName);

    return containsConceptMap;
  })

  _.each(selectedConceptMaps, (conceptMap) => {
    const { topics: encodedParameters, issues } = weaveTopics(conceptMap, 1, {
      generatorOptions: { strictMode: true },
    });

    allEncodedParameters = [...allEncodedParameters, ...encodedParameters];
    allIssues = [...allIssues, ...issues];
  });

  if (allIssues.length > 0) {
    console.log(allIssues);
    process.exit(1);
  }

  return allEncodedParameters;
};

// Sends a command to the sketch and, when `ws` is a SketchClient, waits until the sketch has applied it.
// (A bare websocket just gets the message, fire and forget.)
const deliverToSketch = async (ws, message) => {
  if (typeof ws.request === "function") {
    return ws.request(message);
  }

  ws.send(JSON.stringify(message));

  return undefined;
};

export const emitGeneratedSketchToServer = async ({ ws, options = {} }) => {
  console.log(
    `[ oavp-webui ] Emitting generated sketch to the sketch`,
  );

  const allEncodedParameters = getAllEncodedParameters(options);

  const objects = [];

  allEncodedParameters.forEach((encodedParameters) => {
    const singleLineParameterSets = encodedParameters.split(
      SINGLE_LINE_PARAMETER_SET_DELIMITER,
    );

    singleLineParameterSets.forEach((singleLineParameterSet) => {
      const { overrides, objectName, objectTags } =
        getOverridesFromParameterSet(singleLineParameterSet);

      objects.push({
        oavpObject: objectName,
        params: overrides,
        id: `${objectName}${objectTags.length > 0 ? `_${objectTags.join("_")}` : ""
          }_${shortid.generate()}`,
      });
    });
  });

  setGeneratorObject(objects);

  rand.cache = {};

  const message = {
    command: options.isFeelingLucky ? "regenerate" : "write-objects",
    objects,
    seed: rand(0, 100),
  };


  await deliverToSketch(ws, message);
  console.log(`[ oavp-webui ] WebSocket command sent: ${message.command}`);
  return objects;
};

export const loadSketchDataObjectToServer = async ({ ws, sketchDataObject }) => {
  console.log(
    `[ oavp-webui ] Loading sketchDataObject to the sketch`,
  );

  const objects = sketchDataObject.objects.map(({ shape, name, properties }) => {
    const overrides = properties.map(({ property, value }) => {
      const type = _.find(OAVP_OBJECT_PROPERTIES, { property }).type;

      return { property, type, value }
    }).filter(({ property, value }) => {
      const { defaultValue } = _.find(OAVP_OBJECT_PROPERTIES, { property });

      return value !== defaultValue;
    });

    return {
      oavpObject: shape,
      id: name,
      params: overrides
    }
  });

  const colors = Object.keys(sketchDataObject.colors).reduce((mapping, key) => {
    const { int } = sketchDataObject.colors[key];

    mapping[key] = int;

    return mapping;
  }, {});

  const paletteArrayString = Object.keys(sketchDataObject.colors).map(
    key => sketchDataObject.colors[key].value
  ).sort().join(',');

  const seed = sketchDataObject.seed;

  const message = {
    command: "load",
    seed,
    objects,
    colors,
    paletteArrayString
  };


  await deliverToSketch(ws, message);
  setGeneratorObject(sketchDataObject.generatorObject);
  console.log(`[ oavp-webui ] WebSocket command sent: ${message.command}`);
  return objects;
};

export const reseedSketchOnServer = async ({ ws, sketchDataObject }) => {
  console.log(
    `[ oavp-webui ] Re-seeding sketchDataObject in the sketch`,
  );

  const reseedObjects = sketchDataObject.generatorObject.map(({ oavpObject, params, id }) => {
    const evaluatedParams = params
      .filter(
        ({ type, ...attributes }) => (type === 'int' || type === 'float') && attributes.eval.includes("rand")
      )
      .map(({ property, type, ...attributes }) => {
        const value = eval(attributes.eval);

        return { property, type, value }
      });

    return {
      oavpObject,
      id,
      params: evaluatedParams
    }
  });

  rand.cache = {};

  const message = {
    command: "reseed",
    seed: rand(0, 100),
    reseedObjects
  };


  await deliverToSketch(ws, message);
  console.log(`[ oavp-webui ] WebSocket command sent: ${message.command}`);
  return reseedObjects;
}

export const toCamelCase = str => (
  str
    .toLowerCase()
    .replace(/[^a-zA-Z0-9]+(.)/g, (m, chr) => chr.toUpperCase())
)
