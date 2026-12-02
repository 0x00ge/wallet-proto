#!/bin/bash

function exit_if() {
    extcode=$1
    msg=$2
    if [ $extcode -ne 0 ]
    then
        if [ "msg$msg" != "msg" ]; then
            echo $msg >&2
        fi
        exit $extcode
    fi
}

echo $GOPATH

# 检查生成插件是否安装
if [ ! -f "$(go env GOPATH)/bin/protoc-gen-go" ] || [ ! -f "$(go env GOPATH)/bin/protoc-gen-go-grpc" ]
then
    echo 'Protocol Buffers plugin for Go is not installed.' >&2
    echo 'Please install it using:' >&2
    echo 'go install google.golang.org/protobuf/cmd/protoc-gen-go@latest' >&2
    echo 'go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@latest' >&2
    exit 1
else
    echo Compiling go interfaces...
    export GO_PATH=$(go env GOPATH)
    export GOBIN=$GO_PATH/bin
    export PATH=$PATH:$GO_PATH/bin

    mkdir -p protobuf/pb/common protobuf/pb/notifier protobuf/pb/riskcontroller protobuf/pb/dapplinkwallet protobuf/pb/walletapi protobuf/pb/walletsign

    # 每个 proto 使用独立输出目录，避免不同 Go package 混在同一目录。
    protoc -I protobuf/proto --go_out=protobuf/pb/common --go_opt=paths=source_relative protobuf/proto/common.proto
    exit_if $? "Failed to generate common protobuf"

    protoc -I protobuf/proto --go_out=protobuf/pb/notifier --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/notifier --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/notifier.proto
    exit_if $? "Failed to generate notifier protobuf"

    protoc -I protobuf/proto --go_out=protobuf/pb/riskcontroller --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/riskcontroller --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/riskcontroller.proto
    exit_if $? "Failed to generate riskcontroller protobuf"

    protoc -I protobuf/proto --go_out=protobuf/pb/dapplinkwallet --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/dapplinkwallet --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/wallerpcservice.proto
    exit_if $? "Failed to generate business protobuf"

    protoc -I protobuf/proto --go_out=protobuf/pb/walletapi --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/walletapi --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/walletapi.proto
    exit_if $? "Failed to generate wallet API protobuf"

    protoc -I protobuf/proto --go_out=protobuf/pb/walletsign --go_opt=paths=source_relative --go-grpc_out=protobuf/pb/walletsign --go-grpc_opt=paths=source_relative,require_unimplemented_servers=false protobuf/proto/walletsign.proto
    exit_if $? "Failed to generate wallet sign protobuf"

    echo Done
fi
