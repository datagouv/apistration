(function () {
  var config = document.currentScript.dataset;

  document.documentElement.dataset.turbo = 'false';

  var options = {
    jsonSampleExpandLevel: 'all',
    expandResponses: '200',
    expandSingleSchemaField: true,
    schemaExpansionLevel: 'all',
    hideDownloadButton: true,
    labels: {
      enum: 'Valeurs possibles',
      enumSingleValue: 'Valeur',
      enumArray: 'Éléments',
      default: 'Valeur par défaut',
      deprecated: 'Déprécié',
      example: 'Exemple',
      examples: 'Exemples',
      recursive: 'Récursif',
      arrayOf: 'Tableau de ',
      webhook: 'Événement',
      const: 'Valeur',
      noResultsFound: 'Aucun résultat',
      download: 'Télécharger',
      downloadSpecification: 'Télécharger la spécification OpenAPI',
      responses: 'Réponses',
      callbackResponses: 'Réponses de rappel',
      requestSamples: 'Exemples de requête',
      responseSamples: 'Exemples de réponse'
    },
    theme: {
      colors: {
        success: { main: '#18753c' },
        error: { main: '#ce0500' }
      },
      schema: { typeNameColor: '#555555' }
    }
  };

  var redocScript = document.createElement('script');

  redocScript.src = config.redocUrl;
  redocScript.onload = function () {
    Redoc.init(config.specUrl, options, document.getElementById('redoc_container'));
  };

  document.documentElement.firstChild.appendChild(redocScript);
})();
