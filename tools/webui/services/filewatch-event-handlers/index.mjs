import fs from 'fs';

import {
  DIRECTORY_PATH,
  DUMP_FILE_PATH,
  EXPORT_FILE_DIR,
  EXPORT_FILE_NAME,
  EXPORT_IMAGE_NAME,
  TARGET_FILE_NAME,
  SANDBOX_CONCEPT_MAPS_FILE_NAME
} from '../../constants.mjs'

import {
  handlePresetEvent,
  handleExportFileEvent,
  handleExportImageEvent,
  handleSandboxConceptMapsFileEvent
} from './helpers.mjs'

// `sketch` is the connection to the oavp sketch, `browsers` reaches every open webui page.
const setupFilewatchEventHandlers = ({ sketch, browsers }) => {
  console.log([
    `[ oavp-webui:filewatch ] Watching for changes to ${TARGET_FILE_NAME}`,
    `[ oavp-webui:filewatch ] Watching for changes to ${EXPORT_FILE_NAME}`,
    `[ oavp-webui:filewatch ] Dumping generated presets into to ${DUMP_FILE_PATH}`,
    `[ oavp-webui:filewatch ] Saving exported sketches to ${EXPORT_FILE_DIR}`
  ].join('\n'));

  fs.watch(DIRECTORY_PATH, (eventType, filename) => {
    if (filename === TARGET_FILE_NAME) handlePresetEvent({ wsClients: browsers });
    if (filename === EXPORT_FILE_NAME) handleExportFileEvent();
    if (filename === EXPORT_IMAGE_NAME) handleExportImageEvent();
    if (filename === SANDBOX_CONCEPT_MAPS_FILE_NAME) handleSandboxConceptMapsFileEvent(sketch);
  });
}

export default setupFilewatchEventHandlers;
