# THE DAY BUSINESS RDC — Flutter V4 connecté

Copie de travail de l’application immobilière Flutter V4, conservant ses écrans et données locales de démonstration, avec un catalogue partagé ajouté sur Supabase.

## Ce qui est en place

- Catalogue immobilier avec recherche, filtres, favoris enregistrés sur le téléphone et fiches détaillées.
- Partage natif d’une fiche via les applications installées sur le téléphone.
- Le partage d’un bien crée une composition verticale 4:5 photo-only, sans titre, prix, localisation, référence ni logo ajouté sur les pixels de la photo ; Facebook reçoit donc une vraie image jointe dans la feuille de partage Android.
- Bande défilante animée « Vous servir est notre priorité » sous le logo.
- Base Supabase créée en région Paris : projet `the-day-business-rdc` (`lerbxbrtbndnwdewvabi`).
- Table `public.properties` : annonces, statut, prix, localisation, description, type, image, auteur et dates.
- Table `public.app_admins` : registre de l’Administrateur principal (compte actuellement autorisé : `immotheday@gmail.com`).
- Table `public.app_team_members` : équipe active; l’Administrateur principal attribue des fonctions distinctes par membre. Les rôles « administrateur », « annonceur » et « propriétaire » ne donnent pas automatiquement des droits.
- Sécurité RLS : le principal garde tous les droits; les autres comptes ne reçoivent que les fonctions explicitement cochées, également vérifiées côté base.
- Lecture Supabase intégrée à Flutter, avec mises à jour temps réel des annonces publiées et rechargement manuel en cas de réseau indisponible.
- Espace « Gérer les annonces » : connexion par lien e-mail, formulaire sans champ « Nom du bien », liste des annonces et actions selon les droits accordés. Le titre est généré à partir du type et de la commune/quartier, puis peut être modifié après création.
- Un membre doté de la fonction de gestion des biens peut ajouter, remplacer, réordonner ou retirer des médias sans supprimer l’annonce. Les ajouts et remplacements restent en attente jusqu’à **Enregistrer**; **Annuler** ne téléverse rien. Les URL et l’image principale sont ensuite mises à jour dans Supabase. Retirer une URL de l’annonce ne supprime pas automatiquement l’objet correspondant du bucket.
- Rubrique de médias dans le formulaire : choix multiple des photos, capture photo, choix/filmage vidéo, aperçus et carrousel photo/vidéo dans la fiche du bien.
- Stockage Supabase `property-media` : jusqu’à 10 photos et 3 vidéos par annonce, avec une limite de 50 Mo par fichier et compression des photos à la sélection.
- La sélection et la capture des photos ne demandent plus de recompression ni de redimensionnement automatique : les fichiers originaux sont conservés autant que la limite de 50 Mo le permet. Un filigrane déjà incrusté par le fabricant du téléphone reste une partie de la photo et n’est pas supprimé.
- Les fichiers du bucket sont lisibles par URL publique afin que les clients puissent afficher les médias ; les fonctions d’envoi/remplacement et de suppression sont séparées dans la migration de délégation.
- L’URL de retour Auth `thedaybusinessrdc://auth-callback/` est autorisée dans Supabase et déclarée dans le manifeste Android.
- Les demandes de biens faites par le formulaire client restent des demandes locales transmises à l’équipe via WhatsApp ; elles ne sont pas publiées automatiquement.
- Depuis chaque fiche, le bouton « Demander une visite » ouvre un formulaire V4 recueillant le nom, le téléphone, le message et le consentement, puis tente d’enregistrer la demande privée dans `visit_requests` ; WhatsApp reste le repli si la table n’est pas encore disponible.
- L’administration V4 permet aussi de créer, modifier, retirer, supprimer et marquer les annonces comme disponibles, réservées, vendues ou louées ; le même champ `availability_status` est partagé avec le site.
- La fonction CRM affiche les demandes de visite enregistrées et permet d’en suivre le statut et l’affectation, ou d’ajouter une note interne. Elle ouvre les coordonnées et messages privés des clients.
- Les fiches V4 proposent aussi un lien Google Maps basé sur l’adresse ou les coordonnées facultatives, sans demander la position du client.
- L’administration V4 présente des indicateurs commerciaux agrégés uniquement aux comptes ayant cette fonction; le compteur visiteurs public du site reste lisible par tous.
- L’Administrateur principal gère l’équipe et ses droits. Un membre avec fonction CRM peut attribuer une demande à un membre actif via un annuaire minimal (nom, e-mail, rôle), sans accès au téléphone ou aux droits privés des collègues.
- Le catalogue client permet de combiner recherche, type de bien, favoris et disponibilité (disponible, réservé, vendu ou loué) ; les favoris sont conservés localement sur l’appareil.
- L’administration V4 affiche les alertes de nouvelles demandes et de changements CRM, avec possibilité de les marquer comme lues.
- L’espace d’administration accepte le principal et les membres actifs auxquels il a accordé des fonctions. Seul le principal gère l’équipe et les permissions; chaque action reste soumise aux politiques Supabase.
- L’ajout d’un membre dans l’équipe ne crée pas son compte Supabase Auth. Le compte e-mail doit être créé/autorisé séparément; la connexion mobile désactive la création automatique d’utilisateurs.
- Les missions terrain et le journal d’audit sont dans Flutter V4, pas dans l’administration web. Un nouveau départ mission exige une vérification en ligne et une lecture réussie du stockage sécurisé; une queue d’un autre compte ou illisible bloque tout remplacement. Le droit stocké de façon sécurisée ne reprend qu’une mission déjà démarrée et expire après 24 h. Une révocation ou un droit invérifiable arrête le GPS sans effacer la queue; la fin locale n’est possible que si le stockage est lisible. Si la lecture échoue, le GPS peut être arrêté sans modifier la mission. Supabase revalide l’autorisation à la synchronisation; la mission ne passe à « terminée » qu’après l’envoi des positions. Les erreurs de réseau, GPS ou stockage restent visibles et une queue déjà sauvegardée n’est pas écrasée. Les coordonnées et l’heure de capture sont déclarées par l’appareil, pas certifiées.

## Connexion administrateur

1. **À faire seulement après l’accord explicite pour la tâche finale :** préparer un paquet de test séparé ou un appareil de test. La source de référence est `1.0.12+13`; ne pas tenter de remplacer ou désinstaller l’application actuelle sans stratégie de test distincte.
2. Dans le menu, ouvrir **Gérer les annonces**.
3. Appuyer sur **Recevoir le lien de connexion**. Supabase enverra un lien à `immotheday@gmail.com`.
4. Ouvrir le message sur le même téléphone et toucher le lien pour revenir dans l’application.
5. Dans **Photos et vidéos du bien**, choisir des photos ou prendre une photo, puis choisir une vidéo ou en filmer une. Les miniatures sélectionnées s’affichent avant l’envoi.
6. Remplir le type, la commune/quartier, la disponibilité, le prix et la description, puis ajouter si besoin des photos ou vidéos. Le titre est généré automatiquement depuis le type et la localisation. Choisir ensuite **Publier pour les clients** pour enregistrer l’annonce dans le catalogue, ou **Partager sur les réseaux sociaux** pour ouvrir la feuille de partage native avec le texte et les médias sélectionnés.

Chaque fichier doit faire au plus 50 Mo (limite de l’offre Supabase gratuite). Les médias d’une annonce publiée sont accessibles publiquement avec leur URL, comme le reste de l’annonce.

Le serveur vérifie le compte et les fonctions autorisées à chaque lecture/écriture : cacher un bouton ne constitue pas la sécurité, les politiques RLS et la migration de délégation doivent bloquer les autres comptes.

## Compilation Android — tâche finale uniquement

La version déclarée par ce dossier source est `1.0.12+13`, avec l’identifiant `cd.thedaybusinessrdc.app`. **Aucun APK/AAB n’a été généré. Ne pas installer cette copie par-dessus l’application actuelle** : une désinstallation peut faire perdre les données locales. Un essai nécessite d’abord un appareil ou paquet de test distinct et un environnement Supabase de test. Le minimum effectif de cette copie Flutter 3.47.8 est Android 7.0 (API 24); Android 6.0/API 23 et versions antérieures ne sont pas couvertes. La configuration Gradle utilise une clé de production lorsque `android/key.properties` est présent ; sans ce fichier, elle reste signée en debug pour le développement local. La checklist Play Store se trouve dans `docs/play-store-release-checklist.md`.

Cette copie est en mode test fail-closed par défaut : elle refuse de démarrer sans **URL HTTPS et clé publishable** d’un projet isolé, distinct de l’hôte par défaut. Le client web de test est maintenant configuré dans `thedayrdc-web/database-config.test.js`. Pour Flutter, fournir `--dart-define=TDB_USE_SUPABASE_TEST=true`, `--dart-define=TDB_SUPABASE_TEST_URL=https://aerviuozxyyvcxtiuiln.supabase.co` et `--dart-define=TDB_SUPABASE_TEST_PUBLISHABLE_KEY=...` au lancement. Pour un éventuel paquet de production, basculer explicitement vers le backend de production seulement lors de la tâche finale autorisée (`--dart-define=TDB_USE_SUPABASE_TEST=false`). Ne jamais utiliser ni fournir une clé `service_role`.

Les commandes ci-dessous sont une procédure future seulement; ne lancer la compilation qu’à la tâche finale et après accord explicite. Elles n’ont pas été exécutées pendant cette reprise.

Depuis ce dossier, avec Flutter et le SDK Android installés :

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

Fichier créé par Flutter :

```text
build/app/outputs/flutter-apk/app-release.apk
```

## Informations Supabase

- Région : Paris (`eu-west-3`).
- Le coût de création indiqué par Supabase au moment de la création : 0 par mois (l’offre gratuite reste soumise aux limites et conditions de Supabase).
- Le schéma de base, les anciennes politiques d’équipe et les règles de délégation sont dans `supabase/schema.sql`, `supabase/team-role-permissions.sql`, `supabase/field-missions.sql`, `supabase/enhanced-property-trust-audit.sql` et `supabase/delegated-access.sql`. Ces migrations ont été appliquées et vérifiées sur le projet isolé `the-day-business-rdc-test`; la production n’a pas été modifiée.
- La clé présente dans le client Flutter est une clé publique publishable ; aucune clé `service_role` n’est intégrée à l’application.
- Les annonces partagées ne sont visibles qu’aux appareils ayant installé cette version connectée. Les anciennes APK V4 non connectées ne synchronisent pas avec la nouvelle base.

## Limites du partage social

Le choix « Partager sur les réseaux sociaux » enregistre d’abord une entrée dans l’historique local, puis ouvre la feuille native Android avec le titre généré, la description, le prix, le lieu et les médias sélectionnés. L’utilisateur choisit ensuite l’application disponible ; l’application ne publie pas automatiquement sur Facebook, Instagram, TikTok, YouTube ou X. La publication automatique par API nécessiterait une intégration et les autorisations propres à chaque réseau.

Lorsque Facebook est installé, l’utilisateur choisit Facebook dans cette feuille et l’image jointe peut être publiée dans le format accepté par Facebook. L’application ne peut pas publier silencieusement à la place de l’utilisateur.

## Coordonnées de l’entreprise

- E-mail : immotheday@gmail.com
- Vodacom : +243 829 325 793
- Orange : +243 850 765 454
- WhatsApp : +243 996 822 203


## Reprise du replay et données structurées

Le dossier `web/` conserve les fichiers d’origine de la cible Flutter Web V4. Le site immobilier statique restauré depuis le replay est dans `thedayrdc-web/`, avec ses fichiers SEO, son formulaire d’administration et ses scripts SQL de statistiques. Le titre admin est proposé automatiquement comme Type — Lieu, sans champ titre obligatoire; l’équipe peut modifier les titres ensuite. Le panneau admin comprend la file de signalements (statut et note de résolution), accessible après activation de la migration/RLS. Les annonces du site se partagent par `?bien=REFERENCE`; l’application ajuste les balises Open Graph/Twitter/canonical côté navigateur. Les aperçus sociaux des bots sans JavaScript peuvent encore afficher les métadonnées génériques : une fonction serveur ou un pré-rendu par fiche est requis pour garantir le rendu des métadonnées par annonce. Voir `thedayrdc-web/README.md`.

Les nouvelles fiches peuvent stocker vente/location, montant numérique, devise USD/CDF, chambres, surface, dimensions et équipements. Les annonces V4 sans ces valeurs restent lisibles. Les administrateurs peuvent marquer une annonce comme vérifiée et les clients la signaler; la file de modération et le journal d’audit sont inclus dans la migration additive `supabase/enhanced-property-trust-audit.sql`. Cette migration n’a pas été exécutée sur Supabase; jusque-là, ces fonctionnalités backend ne sont pas opérationnelles sur la base en production.

## Compatibilité Android de la prochaine version

Le minimum effectif est API 24 (Android 7.0), imposé par le Flutter 3.47.8 installé; Android 6/API 23 n’est donc pas pris en charge par cette copie. Aucune ABI n’est exclue afin que l’APK universel final puisse inclure les architectures prises en charge par Flutter et ses plugins. GPS et caméra sont facultatifs pour l’installation sur des appareils qui n’ont pas ces capteurs; les fonctions correspondantes nécessitent le matériel et les permissions adaptés. Cela vise une large gamme d’appareils Android 7+ sans garantir un fonctionnement sur chaque marque, ROM ou modèle ancien. Des tests réels restent nécessaires.

La version source V4 est `1.0.12+13`. Flutter 3.47.8/Dart 3.13.7 et Android SDK API 36 ont été installés dans l’environnement de travail. `flutter analyze --no-pub` termine sans problème. Aucun APK ni AAB n’a été construit et aucun test sur appareil n’a été réalisé. Les essais multi-ABI, sur Android 7+ et versions récentes, les permissions, les restrictions batterie et la localisation au premier plan restent à valider sur de vrais appareils.
