import http from 'k6/http';
import { check, sleep } from 'k6';
import { Counter } from 'k6/metrics';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:4000';
const TARGET_EMAIL = __ENV.TARGET_EMAIL || 'admin@gestaocarmelo.local';

// Contadores para enxergar exatamente quantas respostas foram bloqueadas ou processadas
const rateLimited = new Counter('login_rate_limited_429');
const processedInvalid = new Counter('login_processed_invalid');
const unexpectedStatus = new Counter('login_unexpected_status');

export const options = {
  scenarios: {
    brute_force_burst: {
      executor: 'ramping-vus',
      startVUs: 1,
      stages: [
        { duration: '10s', target: 5 },  // rajada leve
        { duration: '20s', target: 10 }, // pressão moderada (Pbkdf2 é pesado em CPU)
        { duration: '10s', target: 0 },  // resfriamento
      ],
      gracefulRampDown: '10s',
    },
  },
  thresholds: {
    // Não falha o script por 429 (aqui 429 é comportamento desejado!)
    http_req_duration: ['p(95)<3000'],
  },
};

function extractCsrfToken(html) {
  const patterns = [
    /<meta\s+name="csrf-token"\s+content="([^"]+)"/,
    /<input[^>]*name="_csrf_token"[^>]*value="([^"]+)"/,
    /<input[^>]*value="([^"]+)"[^>]*name="_csrf_token"/,
  ];

  for (const pattern of patterns) {
    const match = html.match(pattern);
    if (match) return match[1];
  }

  return null;
}

export default function () {
  const jar = http.cookieJar();

  // 1. Busca o formulário e extrai o CSRF token da sessão
  const getRes = http.get(`${BASE_URL}/users/log-in`, {
    jar,
    tags: { name: 'login_get' },
  });

  const csrf = extractCsrfToken(getRes.body);
  if (!csrf) {
    unexpectedStatus.add(1);
    sleep(0.5);
    return;
  }

  // 2. Dispara tentativa propositalmente inválida
  const postRes = http.post(
    `${BASE_URL}/users/log-in`,
    {
      _csrf_token: csrf,
      'user[email]': TARGET_EMAIL,
      'user[password]': `SenhaErrada@${__VU}_${__ITER}`,
    },
    {
      jar,
      redirects: 0,
      tags: { name: 'login_post_invalid' },
    }
  );

  if (postRes.status === 429) {
    rateLimited.add(1);
  } else if (postRes.status === 200 || postRes.status === 302) {
    processedInvalid.add(1);
  } else {
    unexpectedStatus.add(1);
  }

  check(postRes, {
    'respondeu sem erro 5xx': (r) => r.status < 500,
    'bloqueado por rate limit (429)': (r) => r.status === 429,
  });

  sleep(0.2);
}
