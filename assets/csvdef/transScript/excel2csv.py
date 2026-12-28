#!/usr/bin/env python
# coding=utf-8
"""
author lingbj
TRUNK\ENV1\BIN_EXTERNEL\RES\CSVDEF
├─autogen
├─translate
└─transScript
将 CSVDEF目录下 translate的表格文件和 当前目录下同名的 csv 文件对比，生成新的文件csv文件 保存到autogen目录
"""
import xlrd
import csv
import os
import sys
from xlrd import xldate_as_tuple
import datetime
from chardet.universaldetector import UniversalDetector


reload(sys)
sys.setdefaultencoding('utf-8')
P_PATH = os.path.abspath(os.path.join(os.getcwd(), "../")) + os.sep
EXCEL_FILE = 'translate'
OUT_CSV = 'autogen'


def get_excel_list(path):
    # 获取Excel文件列表
    excel_file_list = []
    file_list = os.listdir(path)  # os.getcwd()
    for file_name in file_list:
        if file_name.endswith('xlsx'):
            excel_file_list.append(file_name)
    return excel_file_list


def read_excel(name):
    file_path = os.path.join(P_PATH, EXCEL_FILE + os.sep + name + '.xlsx')
    # 读取Excel文件每一行内容到一个列表中
    # return pd.read_excel(file_path)
    # print 'open excel %s' % file_path
    workbook = xlrd.open_workbook(file_path)
    table = workbook.sheet_by_index(0)  # 读取第一个sheet
    nrows = table.nrows
    ncols = table.ncols
    # 从第一行数据开始读
    for rows_read in range(nrows):
        # 每行的所有单元格内容组成一个列表
        row_value = []
        for cols_read in range(ncols):
            # 获取单元格数据类型
            ctype = table.cell(rows_read, cols_read).ctype
            # 获取单元格数据
            nu_str = table.cell(rows_read, cols_read).value
            # 判断返回类型
            # 0 empty,1 string, 2 number(都是浮点), 3 date, 4 boolean, 5 error
            # 是2（浮点数）的要改为String
            if ctype == 2:
                nu_str = int(nu_str)
            if ctype == 3:
                time_int = xldate_as_tuple(nu_str, workbook.datemode)
                # print time_int
                time_int = (1984, 1, 1,) + time_int[3:]
                nu_str = datetime.datetime(*time_int).strftime('%H:%M:%S')
                # print 'date: %s' % nu_str
            row_value.append(nu_str)
        yield row_value


def xlsx_to_csv(csv_file_name, row_value):
    # 生成csv文件
    with open(csv_file_name, 'ab') as f:
        write = csv.writer(f)
        write.writerow([unicode(s).encode("utf-8") for s in row_value])


def write_to_csv(file_name, list_data):
    write_to_file = os.path.join(P_PATH, OUT_CSV + os.sep + file_name + '.csv')
    with open(write_to_file, 'wb') as f:
        writer = csv.writer(f, quoting=csv.QUOTE_MINIMAL)
        for row in list_data:
            writer.writerow(row)
    pass


def get_encode_info(file):
    with open(file, 'rb') as f:
        detector = UniversalDetector()
        for line in f.readlines():
            detector.feed(line)
            if detector.done:
                break
        detector.close()
        return detector.result['encoding']


def read_file(file):
    with open(file, 'rb') as f:
        return f.read()


def write_file(content, file):
    with open(file, 'wb') as f:
        f.write(content)


def convert_encode2utf8(file, original_encode, des_encode):
    file_content = read_file(file)
    file_decode = file_content.decode(original_encode, 'ignore')
    file_encode = file_decode.encode(des_encode)
    write_file(file_encode, file)


def check_convert_encode(filename):
    encode_info = get_encode_info(filename)
    if encode_info != 'utf-8':
        convert_encode2utf8(filename, encode_info, 'utf-8')
    # encode_info = get_encode_info(filename)
    # print(encode_info)


def read_csv(file_name):
    params_csv_file = os.path.join(P_PATH, "%s.csv" % file_name)
    # print params_csv_file
    if not os.path.exists(params_csv_file):
        return ""
    check_convert_encode(params_csv_file)
    if os.path.exists(params_csv_file):
        csv_reader = csv.reader(open(params_csv_file, 'rb'))
        return csv_reader
    else:
        return ""


def duplicate_column_index(left_column, right_column):
    duplicate_map = {}
    for index_i in range(len(left_column)):
        for index_j in range(len(right_column)):
            if left_column[index_i] == right_column[index_j]:
                duplicate_map.update({index_i: index_j})
                break
    # print duplicate_index
    return duplicate_map


def remove_duplicate_column(csv_row, trans_row, duplicate_index_map):
    # print "list csv_row:%s \n trans_row:%s" % (csv_row, trans_row)
    # print "%s:%s" % (len(csv_row), len(trans_row))
    # print duplicate_index_map
    for k, v in duplicate_index_map.items():
        # print "%s:%s" % (k, v)
        csv_row[k] = trans_row[v]
    trans_index = duplicate_index_map.values()
    trans_row_new = [trans_row[i] for i in range(len(trans_row)) if i not in trans_index]
    del trans_row[:]
    trans_row.extend(trans_row_new)


def get_comment_column(row_data):
    return [index for index in range(len(row_data)) if len(row_data[index]) == 0 or (
                index < 27 and row_data[index] == 'TypeDesc')]


def remove_comment_column(target_row, comment_index):
    # print comment_index
    row_new = [target_row[i] for i in range(len(target_row)) if (i not in comment_index)]
    return row_new


def replaceStr(row_list):
    for i in range(len(row_list)):
        val = row_list[i]
        if isinstance(val, unicode):
            row_list[i] = val.replace('#r', '\n')
            # print row_list[i]


def merge_params_trans_csv(file_name):
    book = read_csv(file_name)
    csv_list = list(book)

    # book_trans = read_csv(r"translate\csvOut\%s" % file_name)
    book_trans = read_excel(file_name)
    trans_list = list(book_trans)
    # 获取第2行的列名称;将其中的空字符列索引提取出来
    # 去除空列数据
    # 获取2个csv中相同的列索引，用翻译的的内容替换配置表csv内容
    # 删除翻译表中重复的列数据
    # 合并2列数据

    csv_len, trans_len = len(csv_list), len(trans_list)
    # 防止列表为空
    if csv_len < 1:
        csv_list = [[]]
    if trans_len < 1:
        trans_list = [[]]
    duplicate_column = {}
    # 提取空列名
    comment_column = {'csv_comment': [], 'trans_comment': []}
    if csv_len > 2:
        comment_column.update({'csv_comment': get_comment_column(csv_list[1])})
    else:
        comment_column.update({'csv_comment': []})
    if trans_len > 2:
        comment_column.update({'trans_comment': get_comment_column(trans_list[1])})
    else:
        comment_column.update({'trans_comment': []})

    if csv_len > 2 and trans_len > 2:   # 第2行是列的英文名称
        # print "origin size: %s:%s" % (len(csv_list[1]), len(trans_list[1]))
        # comment_column = get_comment_column(csv_list[1], trans_list[1])
        if len(comment_column) > 0:
            csv_list[1] = remove_comment_column(csv_list[1], comment_column.get('csv_comment'))
            trans_list[1] = remove_comment_column(trans_list[1], comment_column.get('trans_comment'))
        # print "after remove comment size: %s:%s" % (len(csv_list[1]), len(trans_list[1]))
        duplicate_column = duplicate_column_index(csv_list[1], trans_list[1])

    max_len = max(csv_len, trans_len)
    concreate_list = []
    if (csv_len < 3) and (trans_len > 3):
        if len(comment_column.get('trans_comment')) > 0:
            for index in range(trans_len):
                trans_list[index] = remove_comment_column(trans_list[index], comment_column.get('trans_comment'))
        concreate_list = trans_list
    else:
        for index in range(max_len):
            # print csv_list[index]
            # print trans_list[index]
            if index >= csv_len:
                csv_list.append(len(csv_list[index - 1]) * [''])
            if index >= trans_len:
                break
                # trans_list.append(len(trans_list[index - 1]) * [''])
            if index != 1:  # 前面已经修改过了
                csv_list[index] = remove_comment_column(csv_list[index], comment_column.get('csv_comment'))
                trans_list[index] = remove_comment_column(trans_list[index], comment_column.get('trans_comment'))

            if len(duplicate_column) > 0:
                remove_duplicate_column(csv_list[index], trans_list[index], duplicate_column)
            result = csv_list[index] + trans_list[index]
            replaceStr(result)
            concreate_list.append(result)
            # print result
    write_to_csv(file_name, concreate_list)


if __name__ == '__main__':
    # 获取Excel列表
    excel_list = get_excel_list(os.path.join(P_PATH, EXCEL_FILE))
    csv_out_dir = os.path.join(P_PATH, OUT_CSV)
    if not os.path.exists(csv_out_dir):
        os.makedirs(csv_out_dir)
    # excel文件生成csv数据内容
    for excel_name in excel_list:
        # 读取 excel 翻译文件
        # 读取 csv  配置文件
        # 合并 excel csv 文件
        print excel_name
        out_file_name = excel_name.split(".")[0]
        # 合并翻译csv &数据参数csv
        merge_params_trans_csv(out_file_name)
    print('Excel文件转csv文件结束 ')


