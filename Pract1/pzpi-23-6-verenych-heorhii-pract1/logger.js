// Читає конфігурацію та пише в консоль, з якими параметрами відкрито сторінку
const LEVELS = ["debug", "info", "error"];

function createLogger(minLevel) {
  return (level, message) => {
    if (LEVELS.indexOf(level) < LEVELS.indexOf(minLevel)) return;
    console[level](`${new Date().toISOString()} [${level}] ${message}`);
  };
}

fetch("config.json")
  .then((response) => {
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    return response.json();
  })
  .then((config) => {
    const log = createLogger(config.logLevel);
    log("debug", `port: ${config.port}`);
    log("info", `${config.name} ${config.version}, env: ${config.env}`);
  })
  .catch((error) => createLogger("error")("error", `config.json: ${error.message}`));
