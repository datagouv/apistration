# Liste des API où on est whitelistés ou en mTLS

Pour accéder à certaines API nos IP ont été mises sur liste blanche / whitelist.

API Entreprise :

- Banque de France ;
- GIP-MDS ;
- EORI ;
- MSA ;
- DGFiP (APIM, Adélie)

API Particulier :

- FranceConnect ;
- GIP-MDS ;
- Quotient Familial v2 ;
- Complémentaire Santé Solidaire ;
- SIV2, ministère de l'Intérieur (immatriculation des véhicules) : IPv4 et plages IPv6 /64

On a de l'échange de certificats RGS (mTLS) avec :

- Banque de France ;
- ProBTP

Les certificats Let'sEncrypt ne sont pas facilement reconnus par les FD et ne sont pas authorisé par l'homologation de sécurité.

Les contacts peuvent être trouvés dans le CRM.
