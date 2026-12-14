// ============================================================
//  Classification de blocs Minecraft 1.21.1 via blockEntityId
//  (identifiants numeriques stables depuis l'aplat 1.13 ;
//  netherite/cuivre = ajouts 1.16/1.17, amethyst = 1.17).
//  A inclure apres common.glsl dans les passes gbuffers.
// ============================================================

uniform int blockEntityId;

// Blocs metalliques (PBR : f0 colore, reflet fort).
bool isMetalBlock(int id) {
    return id == 41   // bloc d'or
        || id == 42   // bloc de fer
        || id == 57   // bloc de diamant
        || id == 133  // bloc d'emeraude
        || id == 22   // bloc de lapis
        || id == 152  // bloc de redstone
        || id == 173  // bloc de charbon
        || id == 155  // bloc de quartz
        || id == 49   // obsidienne
        || id == 467  // bloc de netherite (1.16+)
        || id == 545  // bloc de cuivre (1.17+)
        || id == 668; // bloc d'amethyste (1.17+)
}

// Blocs translucides : sous-surface scattering (feuilles, glace, slime...).
bool isTranslucentBlock(int id) {
    return id == 18   // feuilles
        || id == 79   // glace
        || id == 161  // feuilles d'azalee
        || id == 162  // feuilles d'azalee fleuries
        || id == 165  // bloc de slime
        || id == 480; // bloc de miel (1.15+)
}

// Blocs emissifs renforces (en plus de la detection par lightmap).
bool isEmissiveBlock(int id) {
    return id == 10 || id == 11   // lave
        || id == 89                // glowstone
        || id == 123 || id == 124  // lampe redstone
        || id == 130               // coffre du boutiste
        || id == 138               // balise
        || id == 169               // lanterne marine
        || id == 198               // champignon lumineux (1.17+)
        || id == 213               // bloc de magma
        || id == 483;              // obsidienne pleureuse (1.16+)
}
