import fs from 'fs';

import {
  DIRECTORY_PATH,
  DUMP_FILE_PATH,
  TARGET_FILE_NAME,
  SANDBOX_CONCEPT_MAPS_FILE_NAME
} from '../../constants.mjs'

import {
  handlePresetEvent,
  handleSandboxConceptMapsFileEvent
} from './helpers.mjs'

// `sketch` is the connection to the oavp sketch, `browsers` reaches every open webui page.
const setupFilewatchEventHandlers = ({ sketch, browsers }) => {
  console.log([
    `[ oavp-webui:filewatch ] Watching for changes to ${TARGET_FILE_NAME}`,
    `[ oavp-webui:filewatch ] Dumping generated presets into to ${DUMP_FILE_PATH}`
  ].join('\n'));

  fs.watch(DIRECTORY_PATH, (eventType, filename) => {
    if (filename === TARGET_FILE_NAME) handlePresetEvent({ wsClients: browsers });
    if (filename === SANDBOX_CONCEPT_MAPS_FILE_NAME) handleSandboxConceptMapsFileEvent(sketch);
  });
}

export default setupFilewatchEventHandlers;
