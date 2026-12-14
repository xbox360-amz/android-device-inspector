# Simula o ADB para testar sem aparelho (dados fictícios)
$linha = $args -join ' '
if ($linha -eq 'devices') { 'List of devices attached'; "FAKE123`tdevice" }
elseif ($linha -like '*getprop') {
    '[ro.product.model]: [SM-G781B]'
    '[ro.board.platform]: [msmnile]'
    '[ro.soc.model]: [SM8150]'
    '[ro.boot.verifiedbootstate]: [green]'
}
elseif ($linha -like '*getenforce') { 'Enforcing' }
