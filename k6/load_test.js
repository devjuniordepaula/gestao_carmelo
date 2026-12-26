import http from 'k6/http';
import { check, sleep, group } from 'k6';

const BASE_URL = __ENV.BASE_URL || 'http://localhost:4000';
const ADMIN_EMAIL = __ENV.ADMIN_EMAIL || 'admin@gestaocarmelo.local';
const ADMIN_PASSWORD = __ENV.ADMIN_PASSWORD || '';

export const options = {
  stages: [
    { duration: '15s', target: 10 },
    { duration: '30s', target: 25 },
    { duration: '15s', target: 0 },
  ],
  thresholds: {
    http_req_failed: ['rate<0.01'],
    'http_req_duration{name:login_page}': ['p(95)<300'],
    'http_req_duration{name:usuarios}': ['p(95)<500'],
    'http_req_duration{name:admin_clientes}': ['p(95)<500'],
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

export function setup() {
  if (!ADMIN_PASSWORD) {
    return { skipAuth: true };
  }

  const jar = http.cookieJar();
  const loginPage = http.get(`${BASE_URL}/users/log-in`, { jar });
  const csrf = extractCsrfToken(loginPage.body);

  if (!csrf) {
    throw new Error('CSRF token não encontrado em /users/log-in');
  }

  const loginRes = http.post(
    `${BASE_URL}/users/log-in`,
    {
      _csrf_token: csrf,
      'user[email]': ADMIN_EMAIL,
      'user[password]': ADMIN_PASSWORD,
    },
    { jar, redirects: 0 }
  );

  check(loginRes, {
    'setup login redirecionou (302)': (r) => r.status === 302,
  });

  const cookies = jar.cookiesForURL(BASE_URL);
  return { skipAuth: false, cookies };
}

export default function (data) {
  group('Páginas públicas', () => {
    const res = http.get(`${BASE_URL}/users/log-in`, {
      tags: { name: 'login_page' },
    });

    check(res, {
      'login_page 200': (r) => r.status === 200,
      'login_page tem formulário': (r) => r.body.includes('name="_csrf_token"'),
    });
  });

  if (!data.skipAuth) {
    const jar = http.cookieJar();
    Object.entries(data.cookies).forEach(([name, values]) => {
      values.forEach((value) => jar.set(BASE_URL, name, value));
    });

    group('Área autenticada (RBAC)', () => {
      const usuariosRes = http.get(`${BASE_URL}/usuarios`, {
        jar,
        tags: { name: 'usuarios' },
      });

      check(usuariosRes, {
        '/usuarios 200': (r) => r.status === 200,
        '/usuarios carregou tabela': (r) => r.body.includes('Usuários'),
      });

      const clientesRes = http.get(`${BASE_URL}/admin/clientes`, {
        jar,
        tags: { name: 'admin_clientes' },
      });

      check(clientesRes, {
        '/admin/clientes 200': (r) => r.status === 200,
      });
    });
  }

  sleep(1);
}
