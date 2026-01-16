const http = require('http');

const data = JSON.stringify({
  userId: 'test-user',
  date: '2026-01-16',
  steps: 1000,
  calories: 100,
  workouts: []
});

const options = {
  hostname: 'localhost',
  port: 3000,
  path: '/api/sync',
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Content-Length': data.length
  }
};

const req = http.request(options, (res) => {
  console.log(`STATUS: ${res.statusCode}`);
  console.log(`HEADERS:`, res.headers);
  res.setEncoding('utf8');
  let body = '';
  res.on('data', (chunk) => {
    body += chunk;
  });
  res.on('end', () => {
    console.log('BODY:', body);
  });
});

req.on('error', (e) => {
  console.error(`PROBLEM WITH REQUEST: ${e.message}`);
});

console.log('Sending test request to http://localhost:3000/api/sync...');
req.write(data);
req.end();
