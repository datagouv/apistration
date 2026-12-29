# Utilisation et edition des credentials

Avant toute chose, lisez la partie sur la gestion des credentials chiffré dans
la [doc officielle de
Rails](https://edgeguides.rubyonrails.org/security.html#environmental-security)

## Production et sandbox

Les credentials de production et sandbox sont dans un fichier unique géré dans
le dépôt `very_ansible`.

## Staging

Le staging a son propre fichier de credentials, également géré dans
`very_ansible`.

## Stockage des documents dans S3 (sandbox Kubernetes)

Les documents que SIADE met en miroir (`Documents::Upload`) partent par défaut
sur Swift (`fog_credentials`, `public_storage_url`). Si la clé optionnelle
`s3_credentials` est présente, ils partent dans un bucket S3 à la place :

```yaml
s3_credentials:
  endpoint: <URL de l'endpoint S3>
  region: <région>
  bucket: <nom du bucket>
  access_key_id: <clé d'accès>
  secret_access_key: <secret>
```

La clé ne doit être lue que par la sandbox : présente dans les
credentials de production, elle y basculerait le stockage. `fog_credentials` doit rester présente, même
factice, car `config/initializers/fog.rb` la lit au démarrage.

Le bucket reste privé : SIADE renvoie une URL présignée qui expire avec le
document (`expires_in`). Droits nécessaires : `s3:PutObject` et
`s3:GetObject`. S3 n'a pas d'équivalent à `X-Delete-After` : poser sur le
bucket une règle de cycle de vie qui expire les objets après 1 jour, sans
quoi rien n'est purgé.

## Base de géolocalisation des IP

La base GeoLite2 est dans le bucket du site (`object_storage` dans ses
credentials), sous la clé `geoip/GeoLite2-Country.mmdb`. SIADE la lit avec sa
propre clé, `geoip_storage`, de même format que `s3_credentials`. Ne jamais
utiliser `s3_credentials` pour cela : en production, elle basculerait le
stockage des documents.

Droit nécessaire : `s3:GetObject`, limité à `geoip/` si l'hébergeur le permet,
car ce bucket contient aussi des documents du site. Le versionnement doit y
rester coupé : la licence de GeoLite2 impose de supprimer les anciennes versions
sous 30 jours.

Sans cette clé et sans copie locale (`tmp/geoip/`), aucun pays n'est connu et
tous les appels passent. La retirer ne coupe donc pas le contrôle : c'est
`mode: off` dans `config/foreign_ips.yml` qui le fait.

## Développement et test

Il n'y a pas de fichier de credentials pour dev/test. Le dossier
`config/credentials/` a été supprimé du dépôt.

En dev/test, `Siade.credentials[:une_cle]` retourne une valeur générée
automatiquement selon le suffixe de la clé :

- Clés contenant `_url` ou terminant par `_domain` → `https://test.host/<nom_cle>`
- Toutes les autres clés → `test_<nom_cle>`

Les clés nécessitant une valeur spécifique (clés RSA, chemins SSL, valeurs
correspondant aux cassettes VCR, etc.) sont définies dans
`spec/support/helpers/test_credentials_setup.rb`.

### Ajouter une nouvelle clé de credential

1. Ajouter la vraie valeur dans les credentials de production (via `very_ansible`)
2. Si la valeur générée automatiquement ne convient pas pour les tests, ajouter
   une valeur spécifique dans `spec/support/helpers/test_credentials_setup.rb`
3. Si un test spécifique a besoin d'une valeur particulière, utiliser le helper
   `stub_credential(:ma_cle, 'ma_valeur')` dans le test

## D'où viennent les credentials

Certains credentials ont été transmis par email ou autre, mais tous les accès qui
sont récupérable depuis Internet doivent être documenté avec un commentaire

- l'URL pour se connecter au service qui sert à récupérer les credentials ;
- l'email/idenfiant pour se connecter

Pour l'email il faut privilégier integration-bouquet-api@api.gouv.fr qui est une
redirection vers une adresse de notre choix (depuis [OVH](https://www.ovh.com/manager/#/web/email_domain/api.gouv.fr/email/redirection)).
Seule la personne spécifiée dans OVH peut théoriquement accéder à l'interface,
si besoin faire une récupération de mot de passe.
