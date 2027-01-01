shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Worn by everything solid while somebody looks out of their own eyes (MB.both_sides, EyeWalk): from down there the underside of a roof
// and the back of a board are seen, which the view from above never shows and which the models do not have.
#include "diorama_inc.gdshaderinc"
