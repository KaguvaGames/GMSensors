// sensors_get_info makes a struct: refresh the table twice a second, not every step
if (--refresh <= 0)
{
    refresh = 30;
    for (var _t = 0; _t < SN_TYPE_COUNT; _t++) infos[_t] = sensors_get_info(_t);
}
