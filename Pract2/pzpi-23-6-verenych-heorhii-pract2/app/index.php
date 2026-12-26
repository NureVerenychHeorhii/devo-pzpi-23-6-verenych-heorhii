<?php
// Навчальний замінник застосунку Symfony: ті самі точки перевірки, що й у конвеєрі.
declare(strict_types=1);
$version = getenv('APP_VERSION') ?: 'dev';
$broken = getenv('APP_BROKEN') ?: '';          // health | runtime: штучні збої для перевірки відкочування
$cache = '/tmp/news-cache.json';
$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$json = function (int $code, array $body): void {
    http_response_code($code);
    header('Content-Type: application/json');
    echo json_encode($body, JSON_UNESCAPED_UNICODE), "\n";
};
if ($path === '/health') {
    $ok = $broken !== 'health';
    $json($ok ? 200 : 503, ['status' => $ok ? 'ok' : 'fail', 'version' => $version, 'cache' => is_file($cache) ? 'warm' : 'cold']);
} elseif ($path === '/warmup') {
    usleep(400000);                             // імітує вибірку стрічки з MySQL та Elasticsearch
    file_put_contents($cache, json_encode(['news' => 20, 'built' => date('c')]));
    $json(200, ['warmed' => true, 'version' => $version]);
} else {
    if ($broken === 'runtime') {                // збій проявляється лише під трафіком, після п'яти запитів
        file_put_contents('/tmp/hits', '.', FILE_APPEND);
        if (filesize('/tmp/hits') > 5) { $json(500, ['error' => 'broken release', 'version' => $version]); return; }
    }
    $hit = is_file($cache);
    if (!$hit) { usleep(400000); }
    header('X-Cache: ' . ($hit ? 'HIT' : 'MISS'));
    $json(200, ['page' => 'news', 'version' => $version, 'cache' => $hit ? 'HIT' : 'MISS']);
}
