import {setGlobalOptions} from "firebase-functions/v2";

import {REGION} from "./config";

// Importé en premier par chaque module qui déclare des fonctions : la région doit être fixée
// avant leur déclaration, sinon elles partent en us-central1.
setGlobalOptions({region: REGION, maxInstances: 10});
