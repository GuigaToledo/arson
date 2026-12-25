// O site do Arson mora em www.guigatoledo.com.br/Arson: quem abre o endereço antigo é levado para lá.
if (location.hostname.endsWith('.github.io')) location.replace('https://www.guigatoledo.com.br/Arson/' + location.pathname.replace(/^\/arson\/?/i, '') + location.search + location.hash);
